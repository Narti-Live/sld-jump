-- SLD Jump update 3: anti-cheat + play streaks and play time.
-- SAFE: only adds tables/columns and replaces functions. No player, score or duel is deleted.
-- Paste into Supabase → SQL Editor → New query → Run. Running it again is safe.

-- 1) Every solo run must be started on the server first; the score is checked against real elapsed time.
create table if not exists public.runs (
  id uuid primary key default gen_random_uuid(),
  player_id bigint not null references public.players(id) on delete cascade,
  loc text,
  started_at timestamptz not null default now(),
  used boolean not null default false
);
create index if not exists runs_player on public.runs (player_id, started_at desc);
alter table public.runs enable row level security;
revoke all on public.runs from anon, authenticated;

create or replace function public.sld_run_start(p_token uuid, p_loc text)
returns uuid language plpgsql security definer set search_path = public as $$
declare pid bigint; rid uuid; last_at timestamptz;
begin
  select player_id into pid from sessions where token = p_token;
  if pid is null then raise exception 'bad_session'; end if;
  select max(started_at) into last_at from runs where player_id = pid;
  if last_at is not null and last_at > now() - interval '2 seconds' then raise exception 'too_fast'; end if;
  delete from runs where player_id = pid and started_at < now() - interval '2 days';
  insert into runs (player_id, loc) values (pid, case when p_loc in ('messe','lager') then p_loc end) returning id into rid;
  return rid;
end $$;

-- Limits measured from a perfect bot (always Döner-Power): ~100 pts/s, ~18 m/s, max game speed 27 m/s.
-- The limits below are well above that, so real players are never blocked.
create or replace function public.sld_submit3(p_token uuid, p_run uuid, p_score int, p_meters int, p_doner int, p_stomps int)
returns json language plpgsql security definer set search_path = public as $$
declare pid bigint; pname text; rn runs; el float; b int; rec int; last_at timestamptz;
        sc int := greatest(0, coalesce(p_score,0)); m int := greatest(0, coalesce(p_meters,0));
begin
  select s.player_id, p.name into pid, pname from sessions s join players p on p.id = s.player_id where s.token = p_token;
  if pid is null then raise exception 'bad_session'; end if;
  select * into rn from runs where id = p_run for update;
  if rn.id is null or rn.player_id <> pid or rn.used then raise exception 'rejected'; end if;
  select max(created_at) into last_at from scores where player_id = pid;
  if last_at is not null and last_at > now() - interval '3 seconds' then raise exception 'too_fast'; end if;
  el := extract(epoch from (now() - rn.started_at));
  update runs set used = true where id = p_run;
  if el < 3 or el > 3 * 3600
     or m > 28 * el + 50
     or sc > 250 * el + 500
     or sc > 15 * m + 800
     or coalesce(p_doner,0) > el / 3 + 5
     or coalesce(p_stomps,0) > el / 2 + 5 then
    raise exception 'rejected';
  end if;
  select coalesce(max(score), 0) into rec from scores;
  insert into scores (player_id, score, meters, doner, stomps, loc) values (pid, sc, m, p_doner, p_stomps, rn.loc);
  if sc > rec and sc >= 100 then insert into news (kind, a, n) values ('record', pname, sc); end if;
  select max(score) into b from scores where player_id = pid;
  return json_build_object('best', b);
end $$;

-- Old submit functions no longer accept scores (they could be called without playing).
create or replace function public.sld_submit(p_token uuid, p_score int, p_meters int, p_doner int, p_stomps int)
returns json language plpgsql security definer set search_path = public as $$
begin raise exception 'update_needed'; end $$;
create or replace function public.sld_submit2(p_token uuid, p_score int, p_meters int, p_doner int, p_stomps int, p_loc text)
returns json language plpgsql security definer set search_path = public as $$
begin raise exception 'update_needed'; end $$;

-- 2) Duels: both players send a heartbeat. A "win by disconnect" is only allowed if the rival
--    really stopped sending heartbeats, so nobody can claim a win in the middle of a fight.
alter table public.matches add column if not exists p1_seen timestamptz;
alter table public.matches add column if not exists p2_seen timestamptz;

create or replace function public.sld_match_ping(p_token uuid, p_match uuid)
returns void language plpgsql security definer set search_path = public as $$
declare me bigint;
begin
  select player_id into me from sessions where token = p_token;
  if me is null then raise exception 'bad_session'; end if;
  update matches set p1_seen = case when p1 = me then now() else p1_seen end,
                     p2_seen = case when p2 = me then now() else p2_seen end
  where id = p_match and finished_at is null and me in (p1, p2);
end $$;

create or replace function public.sld_match_create(p_token uuid, p_opp text)
returns uuid language plpgsql security definer set search_path = public as $$
declare me bigint; op bigint; mid uuid;
begin
  select player_id into me from sessions where token = p_token;
  if me is null then raise exception 'bad_session'; end if;
  if exists (select 1 from matches where p1 = me and created_at > now() - interval '3 seconds') then raise exception 'too_fast'; end if;
  select id into op from players where lower(name) = lower(btrim(p_opp));
  if op is null or op = me then raise exception 'bad_opponent'; end if;
  insert into matches (p1, p2) values (me, op) returning id into mid;
  return mid;
end $$;

create or replace function public.sld_match_result(p_token uuid, p_match uuid, p_lost boolean,
  p_my_hits int default 0, p_opp_hits int default 0, p_my_m int default 0, p_opp_m int default 0)
returns json language plpgsql security definer set search_path = public as $$
declare me bigint; mt matches; w bigint; l bigint; rw int; rl int; d int; wn text; ln text; ws int;
        wh int; lh int; wm int; lm int; ex float; opp_seen timestamptz;
begin
  select player_id into me from sessions where token = p_token;
  if me is null then raise exception 'bad_session'; end if;
  select * into mt from matches where id = p_match for update;
  if mt.id is null or me not in (mt.p1, mt.p2) then raise exception 'bad_match'; end if;
  if mt.finished_at is not null then
    select name into wn from players where id = mt.winner;
    select name into ln from players where id = case when mt.winner = mt.p1 then mt.p2 else mt.p1 end;
    return json_build_object('winner', wn, 'loser', ln, 'delta', mt.delta,
      'w_rating', (select rating from players where id = mt.winner),
      'l_rating', (select rating from players where id = case when mt.winner = mt.p1 then mt.p2 else mt.p1 end));
  end if;
  if mt.accepted_at is null then raise exception 'bad_match'; end if;
  if p_lost then
    l := me; w := case when mt.p1 = me then mt.p2 else mt.p1 end;
    lh := p_my_hits; wh := p_opp_hits; lm := p_my_m; wm := p_opp_m;
  else
    opp_seen := coalesce(case when mt.p1 = me then mt.p2_seen else mt.p1_seen end, mt.accepted_at);
    if mt.accepted_at > now() - interval '20 seconds' or opp_seen > now() - interval '25 seconds' then raise exception 'too_early'; end if;
    w := me; l := case when mt.p1 = me then mt.p2 else mt.p1 end;
    wh := p_my_hits; lh := p_opp_hits; wm := p_my_m; lm := p_opp_m;
  end if;
  wh := greatest(0, least(coalesce(wh,0), 99)); lh := greatest(0, least(coalesce(lh,0), 99));
  select rating into rw from players where id = w;
  select rating into rl from players where id = l;
  ex := 1.0 / (1 + power(10, (rl - rw) / 400.0));
  d := greatest(1, round(32 * (1 - ex))::int);
  update players set rating = rating + d, wins = wins + 1, streak = streak + 1,
    best_streak = greatest(best_streak, streak + 1), hits_dealt = hits_dealt + wh, hits_taken = hits_taken + lh
    where id = w returning name, streak into wn, ws;
  update players set rating = greatest(0, rating - d), losses = losses + 1, streak = 0,
    hits_dealt = hits_dealt + lh, hits_taken = hits_taken + wh
    where id = l returning name into ln;
  update matches set finished_at = now(), winner = w, reason = case when p_lost then 'ko' else 'forfeit' end,
    delta = d, w_hits = wh, l_hits = lh, w_meters = wm, l_meters = lm where id = p_match;
  insert into news (kind, a, b, n, m) values ('duel', wn, ln, d, ws);
  if sld_tier(rw + d) <> sld_tier(rw) then insert into news (kind, a, b) values ('rank', wn, sld_tier(rw + d)); end if;
  if ws in (3, 5, 10, 20) then insert into news (kind, a, n) values ('streak', wn, ws); end if;
  return json_build_object('winner', wn, 'loser', ln, 'delta', d, 'w_rating', rw + d, 'l_rating', greatest(0, rl - d));
end $$;

-- 3) Spam protection for sign-ups: at most 30 new accounts per 10 minutes.
create or replace function public.sld_register(p_name text, p_pass text)
returns json language plpgsql security definer set search_path = public, extensions as $$
declare n text := btrim(p_name); pid bigint; tok uuid;
begin
  if n !~ '^[A-Za-z0-9ÄÖÜäöüß _.-]{2,20}$' then raise exception 'name_invalid'; end if;
  if char_length(coalesce(p_pass,'')) < 4 then raise exception 'password_short'; end if;
  if (select count(*) from players where created_at > now() - interval '10 minutes') >= 30 then raise exception 'too_fast'; end if;
  if exists (select 1 from players where lower(name) = lower(n)) then raise exception 'name_taken'; end if;
  insert into players (name, pass_hash, last_seen) values (n, crypt(p_pass, gen_salt('bf')), now()) returning id into pid;
  insert into sessions (player_id) values (pid) returning token into tok;
  insert into news (kind, a) values ('join', n);
  return json_build_object('token', tok, 'name', n, 'best', 0, 'rating', 1000);
end $$;

grant execute on function public.sld_run_start(uuid,text), public.sld_submit3(uuid,uuid,int,int,int,int),
  public.sld_match_ping(uuid,uuid) to anon, authenticated;

-- 4) Play streak (workdays only: weekends never break it), days played and time played.
alter table public.players add column if not exists play_seconds int not null default 0;
alter table public.players add column if not exists days_played int not null default 0;
alter table public.players add column if not exists day_streak int not null default 0;
alter table public.players add column if not exists best_day_streak int not null default 0;
alter table public.players add column if not exists last_play_day date;

-- true if every day strictly between a and b is a Saturday or Sunday
create or replace function public.sld_only_weekend_between(a date, b date) returns boolean language sql immutable as $$
  select not exists (select 1 from generate_series(a + 1, b - 1, interval '1 day') d where extract(isodow from d) < 6)
$$;
create or replace function public.sld_cur_streak(last_day date, streak int) returns int language sql stable as $$
  select case when last_day is null then 0
              when last_day >= (now() at time zone 'Europe/Berlin')::date - 1 then streak
              when sld_only_weekend_between(last_day, (now() at time zone 'Europe/Berlin')::date) then streak
              else 0 end
$$;
create or replace function public.sld_mark_play(pid bigint, secs int) returns void
language plpgsql security definer set search_path = public as $$
declare r players; today date := (now() at time zone 'Europe/Berlin')::date; ns int;
begin
  select * into r from players where id = pid for update;
  if r.id is null then return; end if;
  if r.last_play_day is distinct from today then
    ns := case when r.last_play_day is not null and (r.last_play_day = today - 1 or sld_only_weekend_between(r.last_play_day, today))
               then r.day_streak + 1 else 1 end;
    update players set days_played = days_played + 1, day_streak = ns, best_day_streak = greatest(best_day_streak, ns),
      last_play_day = today, play_seconds = play_seconds + greatest(0, coalesce(secs,0)) where id = pid;
    if ns in (5, 10, 20, 40, 60, 100) then insert into news (kind, a, n) values ('daystreak', r.name, ns); end if;
  else
    update players set play_seconds = play_seconds + greatest(0, coalesce(secs,0)) where id = pid;
  end if;
end $$;
revoke all on function public.sld_mark_play(bigint,int) from anon, authenticated, public;

create or replace function public.sld_submit3(p_token uuid, p_run uuid, p_score int, p_meters int, p_doner int, p_stomps int)
returns json language plpgsql security definer set search_path = public as $$
declare pid bigint; pname text; rn runs; el float; b int; rec int; last_at timestamptz;
        sc int := greatest(0, coalesce(p_score,0)); m int := greatest(0, coalesce(p_meters,0));
begin
  select s.player_id, p.name into pid, pname from sessions s join players p on p.id = s.player_id where s.token = p_token;
  if pid is null then raise exception 'bad_session'; end if;
  select * into rn from runs where id = p_run for update;
  if rn.id is null or rn.player_id <> pid or rn.used then raise exception 'rejected'; end if;
  select max(created_at) into last_at from scores where player_id = pid;
  if last_at is not null and last_at > now() - interval '3 seconds' then raise exception 'too_fast'; end if;
  el := extract(epoch from (now() - rn.started_at));
  update runs set used = true where id = p_run;
  if el < 3 or el > 3 * 3600
     or m > 28 * el + 50
     or sc > 250 * el + 500
     or sc > 15 * m + 800
     or coalesce(p_doner,0) > el / 3 + 5
     or coalesce(p_stomps,0) > el / 2 + 5 then
    raise exception 'rejected';
  end if;
  select coalesce(max(score), 0) into rec from scores;
  insert into scores (player_id, score, meters, doner, stomps, loc) values (pid, sc, m, p_doner, p_stomps, rn.loc);
  if sc > rec and sc >= 100 then insert into news (kind, a, n) values ('record', pname, sc); end if;
  perform sld_mark_play(pid, least(el, 3600)::int);
  select max(score) into b from scores where player_id = pid;
  return json_build_object('best', b);
end $$;

create or replace function public.sld_match_result(p_token uuid, p_match uuid, p_lost boolean,
  p_my_hits int default 0, p_opp_hits int default 0, p_my_m int default 0, p_opp_m int default 0)
returns json language plpgsql security definer set search_path = public as $$
declare me bigint; mt matches; w bigint; l bigint; rw int; rl int; d int; wn text; ln text; ws int;
        wh int; lh int; wm int; lm int; ex float; opp_seen timestamptz;
begin
  select player_id into me from sessions where token = p_token;
  if me is null then raise exception 'bad_session'; end if;
  select * into mt from matches where id = p_match for update;
  if mt.id is null or me not in (mt.p1, mt.p2) then raise exception 'bad_match'; end if;
  if mt.finished_at is not null then
    select name into wn from players where id = mt.winner;
    select name into ln from players where id = case when mt.winner = mt.p1 then mt.p2 else mt.p1 end;
    return json_build_object('winner', wn, 'loser', ln, 'delta', mt.delta,
      'w_rating', (select rating from players where id = mt.winner),
      'l_rating', (select rating from players where id = case when mt.winner = mt.p1 then mt.p2 else mt.p1 end));
  end if;
  if mt.accepted_at is null then raise exception 'bad_match'; end if;
  if p_lost then
    l := me; w := case when mt.p1 = me then mt.p2 else mt.p1 end;
    lh := p_my_hits; wh := p_opp_hits; lm := p_my_m; wm := p_opp_m;
  else
    opp_seen := coalesce(case when mt.p1 = me then mt.p2_seen else mt.p1_seen end, mt.accepted_at);
    if mt.accepted_at > now() - interval '20 seconds' or opp_seen > now() - interval '25 seconds' then raise exception 'too_early'; end if;
    w := me; l := case when mt.p1 = me then mt.p2 else mt.p1 end;
    wh := p_my_hits; lh := p_opp_hits; wm := p_my_m; lm := p_opp_m;
  end if;
  wh := greatest(0, least(coalesce(wh,0), 99)); lh := greatest(0, least(coalesce(lh,0), 99));
  select rating into rw from players where id = w;
  select rating into rl from players where id = l;
  ex := 1.0 / (1 + power(10, (rl - rw) / 400.0));
  d := greatest(1, round(32 * (1 - ex))::int);
  update players set rating = rating + d, wins = wins + 1, streak = streak + 1,
    best_streak = greatest(best_streak, streak + 1), hits_dealt = hits_dealt + wh, hits_taken = hits_taken + lh
    where id = w returning name, streak into wn, ws;
  update players set rating = greatest(0, rating - d), losses = losses + 1, streak = 0,
    hits_dealt = hits_dealt + lh, hits_taken = hits_taken + wh
    where id = l returning name into ln;
  update matches set finished_at = now(), winner = w, reason = case when p_lost then 'ko' else 'forfeit' end,
    delta = d, w_hits = wh, l_hits = lh, w_meters = wm, l_meters = lm where id = p_match;
  perform sld_mark_play(w, least(extract(epoch from now() - mt.accepted_at), 1200)::int);
  perform sld_mark_play(l, least(extract(epoch from now() - mt.accepted_at), 1200)::int);
  insert into news (kind, a, b, n, m) values ('duel', wn, ln, d, ws);
  if sld_tier(rw + d) <> sld_tier(rw) then insert into news (kind, a, b) values ('rank', wn, sld_tier(rw + d)); end if;
  if ws in (3, 5, 10, 20) then insert into news (kind, a, n) values ('streak', wn, ws); end if;
  return json_build_object('winner', wn, 'loser', ln, 'delta', d, 'w_rating', rw + d, 'l_rating', greatest(0, rl - d));
end $$;


create or replace function public.sld_me(p_token uuid)
returns json language plpgsql security definer set search_path = public as $$
declare r players; b int;
begin
  select p.* into r from sessions s join players p on p.id = s.player_id where s.token = p_token;
  if r.id is null then raise exception 'bad_session'; end if;
  update players set last_seen = now() where id = r.id;
  select coalesce(max(score), 0) into b from scores where player_id = r.id;
  return json_build_object('name', r.name, 'best', b, 'rating', r.rating, 'wins', r.wins, 'losses', r.losses,
    'day_streak', sld_cur_streak(r.last_play_day, r.day_streak), 'best_day_streak', r.best_day_streak,
    'played_today', r.last_play_day = (now() at time zone 'Europe/Berlin')::date);
end $$;

create or replace function public.sld_profile3(p_name text, p_token uuid default null)
returns json language plpgsql security definer set search_path = public as $$
declare r players;
begin
  select * into r from players where lower(name) = lower(btrim(p_name));
  if r.id is null then raise exception 'not_found'; end if;
  return (sld_profile2(p_name, p_token)::jsonb || jsonb_build_object('day_streak', sld_cur_streak(r.last_play_day, r.day_streak),
    'best_day_streak', r.best_day_streak, 'days_played', r.days_played, 'play_seconds', r.play_seconds))::json;
end $$;
grant execute on function public.sld_profile3(text,uuid) to anon, authenticated;

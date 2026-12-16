-- SLD Jump: full database setup (accounts, Top 10, duels, anti-cheat, streaks). Safe to run again.
-- Paste all of this into Supabase → SQL Editor → New query → Run. Running it again is safe.

create extension if not exists pgcrypto with schema extensions;

create table if not exists public.players (
  id bigint generated always as identity primary key,
  name text not null,
  pass_hash text not null,
  created_at timestamptz not null default now(),
  constraint players_name_ok check (name ~ '^[A-Za-z0-9ÄÖÜäöüß _.-]{2,20}$')
);
create unique index if not exists players_name_lower on public.players (lower(name));

create table if not exists public.sessions (
  token uuid primary key default gen_random_uuid(),
  player_id bigint not null references public.players(id) on delete cascade,
  created_at timestamptz not null default now()
);

create table if not exists public.scores (
  id bigint generated always as identity primary key,
  player_id bigint not null references public.players(id) on delete cascade,
  score int not null check (score between 0 and 1000000),
  meters int, doner int, stomps int,
  created_at timestamptz not null default now()
);
create index if not exists scores_player on public.scores (player_id, score desc);

-- Nobody can read or write the tables directly; only the functions below can.
alter table public.players  enable row level security;
alter table public.sessions enable row level security;
alter table public.scores   enable row level security;
revoke all on public.players, public.sessions, public.scores from anon, authenticated;

create or replace function public.sld_register(p_name text, p_pass text)
returns json language plpgsql security definer set search_path = public, extensions as $$
declare n text := btrim(p_name); pid bigint; tok uuid;
begin
  if n !~ '^[A-Za-z0-9ÄÖÜäöüß _.-]{2,20}$' then raise exception 'name_invalid'; end if;
  if char_length(coalesce(p_pass,'')) < 4 then raise exception 'password_short'; end if;
  if exists (select 1 from players where lower(name) = lower(n)) then raise exception 'name_taken'; end if;
  insert into players (name, pass_hash) values (n, crypt(p_pass, gen_salt('bf'))) returning id into pid;
  insert into sessions (player_id) values (pid) returning token into tok;
  return json_build_object('token', tok, 'name', n, 'best', 0);
end $$;

create or replace function public.sld_login(p_name text, p_pass text)
returns json language plpgsql security definer set search_path = public, extensions as $$
declare r players; tok uuid; b int;
begin
  select * into r from players where lower(name) = lower(btrim(p_name));
  if r.id is null or r.pass_hash <> crypt(coalesce(p_pass,''), r.pass_hash) then
    perform pg_sleep(0.4);
    raise exception 'bad_login';
  end if;
  insert into sessions (player_id) values (r.id) returning token into tok;
  select coalesce(max(score), 0) into b from scores where player_id = r.id;
  return json_build_object('token', tok, 'name', r.name, 'best', b);
end $$;

create or replace function public.sld_me(p_token uuid)
returns json language plpgsql security definer set search_path = public as $$
declare pid bigint; n text; b int;
begin
  select s.player_id, p.name into pid, n from sessions s join players p on p.id = s.player_id where s.token = p_token;
  if pid is null then raise exception 'bad_session'; end if;
  select coalesce(max(score), 0) into b from scores where player_id = pid;
  return json_build_object('name', n, 'best', b);
end $$;

create or replace function public.sld_logout(p_token uuid)
returns void language sql security definer set search_path = public as $$
  delete from sessions where token = p_token;
$$;

create or replace function public.sld_submit(p_token uuid, p_score int, p_meters int, p_doner int, p_stomps int)
returns json language plpgsql security definer set search_path = public as $$
declare pid bigint; last_at timestamptz; b int;
begin
  select player_id into pid from sessions where token = p_token;
  if pid is null then raise exception 'bad_session'; end if;
  select max(created_at) into last_at from scores where player_id = pid;
  if last_at is not null and last_at > now() - interval '3 seconds' then raise exception 'too_fast'; end if;
  insert into scores (player_id, score, meters, doner, stomps)
  values (pid, greatest(0, least(coalesce(p_score,0), 1000000)), p_meters, p_doner, p_stomps);
  select max(score) into b from scores where player_id = pid;
  return json_build_object('best', b);
end $$;

create or replace function public.sld_top(p_limit int default 10)
returns table (name text, best int, games bigint)
language sql security definer set search_path = public as $$
  select p.name, max(s.score)::int as best, count(*) as games
  from scores s join players p on p.id = s.player_id
  group by p.id, p.name
  order by best desc, min(s.created_at) asc
  limit least(greatest(coalesce(p_limit,10),1), 50);
$$;

grant execute on function public.sld_register(text,text), public.sld_login(text,text), public.sld_me(uuid),
  public.sld_logout(uuid), public.sld_submit(uuid,int,int,int,int), public.sld_top(int) to anon, authenticated;

-- Admin helpers (run by hand in the SQL editor, never from the game):
--   Reset a password:  update players set pass_hash = extensions.crypt('newpass', extensions.gen_salt('bf')) where lower(name) = lower('Berk');
--   Delete a player:   delete from players where lower(name) = lower('Spammer');
-- SLD Jump v2.0 database update: duels, points + medals, profiles, news board, Top 10 per map, backups.
-- SAFE: this only ADDS columns, tables and functions. It never drops or deletes any player or score.
-- Paste into Supabase → SQL Editor → New query → Run. Running it again is safe.

alter table public.players add column if not exists rating      int not null default 1000;
alter table public.players add column if not exists wins        int not null default 0;
alter table public.players add column if not exists losses      int not null default 0;
alter table public.players add column if not exists hits_dealt  int not null default 0;
alter table public.players add column if not exists hits_taken  int not null default 0;
alter table public.players add column if not exists streak      int not null default 0;
alter table public.players add column if not exists best_streak int not null default 0;
alter table public.players add column if not exists last_seen   timestamptz;

create table if not exists public.matches (
  id uuid primary key default gen_random_uuid(),
  p1 bigint not null references public.players(id) on delete cascade,
  p2 bigint not null references public.players(id) on delete cascade,
  created_at  timestamptz not null default now(),
  accepted_at timestamptz,
  finished_at timestamptz,
  winner bigint references public.players(id) on delete cascade,
  reason text, delta int, w_hits int, l_hits int, w_meters int, l_meters int
);
create index if not exists matches_finished on public.matches (finished_at desc);

create table if not exists public.news (
  id bigint generated always as identity primary key,
  kind text not null, a text, b text, n int, m int,
  at timestamptz not null default now()
);
create index if not exists news_at on public.news (at desc);

create table if not exists public.sld_admin (k text primary key, v text not null);

alter table public.matches   enable row level security;
alter table public.news      enable row level security;
alter table public.sld_admin enable row level security;
revoke all on public.matches, public.news, public.sld_admin from anon, authenticated;

create or replace function public.sld_tier(r int) returns text language sql immutable as $$
  select case when r >= 1500 then 'champion' when r >= 1350 then 'diamond' when r >= 1250 then 'platinum'
              when r >= 1150 then 'gold' when r >= 1050 then 'silver' else 'bronze' end
$$;

-- register: now also posts "X joined" to the news board
create or replace function public.sld_register(p_name text, p_pass text)
returns json language plpgsql security definer set search_path = public, extensions as $$
declare n text := btrim(p_name); pid bigint; tok uuid;
begin
  if n !~ '^[A-Za-z0-9ÄÖÜäöüß _.-]{2,20}$' then raise exception 'name_invalid'; end if;
  if char_length(coalesce(p_pass,'')) < 4 then raise exception 'password_short'; end if;
  if exists (select 1 from players where lower(name) = lower(n)) then raise exception 'name_taken'; end if;
  insert into players (name, pass_hash, last_seen) values (n, crypt(p_pass, gen_salt('bf')), now()) returning id into pid;
  insert into sessions (player_id) values (pid) returning token into tok;
  insert into news (kind, a) values ('join', n);
  return json_build_object('token', tok, 'name', n, 'best', 0, 'rating', 1000);
end $$;

create or replace function public.sld_login(p_name text, p_pass text)
returns json language plpgsql security definer set search_path = public, extensions as $$
declare r players; tok uuid; b int;
begin
  select * into r from players where lower(name) = lower(btrim(p_name));
  if r.id is null or r.pass_hash <> crypt(coalesce(p_pass,''), r.pass_hash) then
    perform pg_sleep(0.4); raise exception 'bad_login';
  end if;
  insert into sessions (player_id) values (r.id) returning token into tok;
  update players set last_seen = now() where id = r.id;
  select coalesce(max(score), 0) into b from scores where player_id = r.id;
  return json_build_object('token', tok, 'name', r.name, 'best', b, 'rating', r.rating);
end $$;

create or replace function public.sld_me(p_token uuid)
returns json language plpgsql security definer set search_path = public as $$
declare r players; b int;
begin
  select p.* into r from sessions s join players p on p.id = s.player_id where s.token = p_token;
  if r.id is null then raise exception 'bad_session'; end if;
  update players set last_seen = now() where id = r.id;
  select coalesce(max(score), 0) into b from scores where player_id = r.id;
  return json_build_object('name', r.name, 'best', b, 'rating', r.rating, 'wins', r.wins, 'losses', r.losses);
end $$;

-- submit: now also posts a news item when someone beats the all-time solo record
create or replace function public.sld_submit(p_token uuid, p_score int, p_meters int, p_doner int, p_stomps int)
returns json language plpgsql security definer set search_path = public as $$
declare pid bigint; pname text; last_at timestamptz; b int; rec int; sc int := greatest(0, least(coalesce(p_score,0), 1000000));
begin
  select s.player_id, p.name into pid, pname from sessions s join players p on p.id = s.player_id where s.token = p_token;
  if pid is null then raise exception 'bad_session'; end if;
  select max(created_at) into last_at from scores where player_id = pid;
  if last_at is not null and last_at > now() - interval '3 seconds' then raise exception 'too_fast'; end if;
  select coalesce(max(score), 0) into rec from scores;
  insert into scores (player_id, score, meters, doner, stomps) values (pid, sc, p_meters, p_doner, p_stomps);
  if sc > rec and sc >= 100 then insert into news (kind, a, n) values ('record', pname, sc); end if;
  select max(score) into b from scores where player_id = pid;
  return json_build_object('best', b);
end $$;

create or replace function public.sld_match_create(p_token uuid, p_opp text)
returns uuid language plpgsql security definer set search_path = public as $$
declare me bigint; op bigint; mid uuid;
begin
  select player_id into me from sessions where token = p_token;
  if me is null then raise exception 'bad_session'; end if;
  select id into op from players where lower(name) = lower(btrim(p_opp));
  if op is null or op = me then raise exception 'bad_opponent'; end if;
  insert into matches (p1, p2) values (me, op) returning id into mid;
  return mid;
end $$;

create or replace function public.sld_match_accept(p_token uuid, p_match uuid)
returns json language plpgsql security definer set search_path = public as $$
declare me bigint;
begin
  select player_id into me from sessions where token = p_token;
  if me is null then raise exception 'bad_session'; end if;
  update matches set accepted_at = coalesce(accepted_at, now()) where id = p_match and p2 = me and finished_at is null;
  if not found then raise exception 'bad_match'; end if;
  return json_build_object('ok', true);
end $$;

-- result: the LOSER reports a loss (nobody fakes their own defeat).
-- If the loser disconnects, the winner may claim a forfeit 15 s after the duel started.
create or replace function public.sld_match_result(p_token uuid, p_match uuid, p_lost boolean,
  p_my_hits int default 0, p_opp_hits int default 0, p_my_m int default 0, p_opp_m int default 0)
returns json language plpgsql security definer set search_path = public as $$
declare me bigint; mt matches; w bigint; l bigint; rw int; rl int; d int; wn text; ln text; ws int;
        wh int; lh int; wm int; lm int; ex float;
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
    if mt.accepted_at > now() - interval '15 seconds' then raise exception 'too_early'; end if;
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

create or replace function public.sld_match_get(p_match uuid)
returns json language sql security definer set search_path = public as $$
  select case when m.finished_at is null then json_build_object('done', false)
    else json_build_object('done', true, 'winner', w.name, 'delta', m.delta, 'w_rating', w.rating,
      'l_rating', (select rating from players where id = case when m.winner = m.p1 then m.p2 else m.p1 end)) end
  from matches m left join players w on w.id = m.winner where m.id = p_match;
$$;

create or replace function public.sld_rank_top(p_limit int default 10)
returns table (name text, rating int, wins int, losses int)
language sql security definer set search_path = public as $$
  select name, rating, wins, losses from players where wins + losses > 0
  order by rating desc, wins desc limit least(greatest(coalesce(p_limit,10),1), 50);
$$;

create or replace function public.sld_profile(p_name text, p_token uuid default null)
returns json language plpgsql security definer set search_path = public as $$
declare r players; me bigint; b int; g int; pos int; h2h json; recent json;
begin
  select * into r from players where lower(name) = lower(btrim(p_name));
  if r.id is null then raise exception 'not_found'; end if;
  if p_token is not null then select player_id into me from sessions where token = p_token; end if;
  select coalesce(max(score),0), count(*) into b, g from scores where player_id = r.id;
  select count(*) + 1 into pos from players where wins + losses > 0 and rating > r.rating;
  if me is not null and me <> r.id then
    select json_build_object('mine', count(*) filter (where winner = me), 'theirs', count(*) filter (where winner = r.id)) into h2h
    from matches where finished_at is not null and ((p1 = me and p2 = r.id) or (p1 = r.id and p2 = me));
  end if;
  select coalesce(json_agg(x order by x.at desc), '[]'::json) into recent from (
    select m.finished_at as at, (m.winner = r.id) as won, m.delta,
           (select name from players where id = case when m.p1 = r.id then m.p2 else m.p1 end) as opp
    from matches m where m.finished_at is not null and (m.p1 = r.id or m.p2 = r.id)
    order by m.finished_at desc limit 5) x;
  return json_build_object('name', r.name, 'rating', r.rating, 'tier', sld_tier(r.rating), 'wins', r.wins, 'losses', r.losses,
    'hits_dealt', r.hits_dealt, 'hits_taken', r.hits_taken, 'streak', r.streak, 'best_streak', r.best_streak,
    'best', b, 'games', g, 'since', r.created_at, 'pos', case when r.wins + r.losses > 0 then pos end,
    'h2h', h2h, 'recent', recent);
end $$;

create or replace function public.sld_news(p_limit int default 20)
returns table (kind text, a text, b text, n int, m int, at timestamptz)
language sql security definer set search_path = public as $$
  select kind, a, b, n, m, at from news order by at desc limit least(greatest(coalesce(p_limit,20),1), 50);
$$;

-- Backup: returns everything, but only with the backup password you store in sld_admin (see README).
create or replace function public.sld_backup(p_key text)
returns json language plpgsql security definer set search_path = public, extensions as $$
declare h text;
begin
  select v into h from sld_admin where k = 'backup';
  if h is null or h <> crypt(coalesce(p_key,''), h) then perform pg_sleep(0.5); raise exception 'bad_key'; end if;
  return json_build_object('at', now(),
    'players', (select coalesce(json_agg(p), '[]') from players p),
    'scores',  (select coalesce(json_agg(s), '[]') from scores s),
    'matches', (select coalesce(json_agg(m), '[]') from matches m),
    'news',    (select coalesce(json_agg(n), '[]') from news n));
end $$;

grant execute on function public.sld_tier(int), public.sld_register(text,text), public.sld_login(text,text),
  public.sld_me(uuid), public.sld_submit(uuid,int,int,int,int), public.sld_match_create(uuid,text),
  public.sld_match_accept(uuid,uuid), public.sld_match_result(uuid,uuid,boolean,int,int,int,int),
  public.sld_match_get(uuid), public.sld_rank_top(int), public.sld_profile(text,uuid), public.sld_news(int),
  public.sld_backup(text) to anon, authenticated;


-- ---------------------------------------------------------------- v2.0: Top 10 per map + head-to-head records
alter table public.scores add column if not exists loc text;
create index if not exists scores_loc on public.scores (loc, score desc);

create or replace function public.sld_submit2(p_token uuid, p_score int, p_meters int, p_doner int, p_stomps int, p_loc text)
returns json language plpgsql security definer set search_path = public as $$
declare pid bigint; pname text; last_at timestamptz; b int; rec int; sc int := greatest(0, least(coalesce(p_score,0), 1000000));
        lc text := case when p_loc in ('messe','lager') then p_loc end;
begin
  select s.player_id, p.name into pid, pname from sessions s join players p on p.id = s.player_id where s.token = p_token;
  if pid is null then raise exception 'bad_session'; end if;
  select max(created_at) into last_at from scores where player_id = pid;
  if last_at is not null and last_at > now() - interval '3 seconds' then raise exception 'too_fast'; end if;
  select coalesce(max(score), 0) into rec from scores;
  insert into scores (player_id, score, meters, doner, stomps, loc) values (pid, sc, p_meters, p_doner, p_stomps, lc);
  if sc > rec and sc >= 100 then insert into news (kind, a, n) values ('record', pname, sc); end if;
  select max(score) into b from scores where player_id = pid;
  return json_build_object('best', b);
end $$;

create or replace function public.sld_top_loc(p_loc text, p_limit int default 10)
returns table (name text, best int, games bigint)
language sql security definer set search_path = public as $$
  select p.name, max(s.score)::int as best, count(*) as games
  from scores s join players p on p.id = s.player_id
  where s.loc = p_loc
  group by p.id, p.name
  order by best desc, min(s.created_at) asc
  limit least(greatest(coalesce(p_limit,10),1), 50);
$$;

create or replace function public.sld_profile2(p_name text, p_token uuid default null)
returns json language plpgsql security definer set search_path = public as $$
declare base json; r players; rivals json; bm int; bl int;
begin
  base := sld_profile(p_name, p_token);
  select * into r from players where lower(name) = lower(btrim(p_name));
  select coalesce(json_agg(x order by x.total desc, x.w desc), '[]'::json) into rivals from (
    select o.name as opp, count(*) filter (where q.winner = r.id) as w, count(*) filter (where q.winner <> r.id) as l, count(*) as total
    from (select m.winner, case when m.p1 = r.id then m.p2 else m.p1 end as oid
          from matches m where m.finished_at is not null and (m.p1 = r.id or m.p2 = r.id)) q
    join players o on o.id = q.oid group by o.name) x;
  select coalesce(max(score),0) into bm from scores where player_id = r.id and loc = 'messe';
  select coalesce(max(score),0) into bl from scores where player_id = r.id and loc = 'lager';
  return (base::jsonb || jsonb_build_object('rivals', rivals, 'best_messe', bm, 'best_lager', bl,
    'online_at', r.last_seen))::json;
end $$;

grant execute on function public.sld_submit2(uuid,int,int,int,int,text), public.sld_top_loc(text,int),
  public.sld_profile2(text,uuid) to anon, authenticated;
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


-- ===== update 4: password reset with admin approval =====
-- SLD Jump update 4: password reset only with the admin's approval, in person. Safe to run again.
-- How it works:
--   1. A player who forgot the password taps "Forgot password?", enters name + new password and gets a 4-digit code.
--      The new password is stored (encrypted) but NOT active yet.
--   2. The player shows the code to the admin in person.
--   3. The admin approves it: in the game (hidden admin screen, protected by the admin passphrase)
--      or here in the SQL editor:  select sld_reset_approve('Berk', '4821');
-- Set your admin passphrase once (at least 10 characters), here in the SQL editor:
--      select sld_set_admin_pin('your own long secret passphrase');

create extension if not exists pgcrypto with schema extensions;

create table if not exists public.reset_requests (
  id bigint generated always as identity primary key,
  player_id bigint not null references public.players(id) on delete cascade,
  new_hash text not null,
  code text not null,
  status text not null default 'pending',
  created_at timestamptz not null default now(),
  decided_at timestamptz
);
create index if not exists reset_requests_pending on public.reset_requests (status, created_at desc);
alter table public.reset_requests enable row level security;
revoke all on public.reset_requests from anon, authenticated;

-- player: ask for a reset (does nothing until the admin approves)
create or replace function public.sld_reset_request(p_name text, p_pass text)
returns json language plpgsql security definer set search_path = public, extensions as $$
declare pid bigint; pname text; c text;
begin
  if char_length(coalesce(p_pass,'')) < 4 then raise exception 'password_short'; end if;
  select id, name into pid, pname from players where lower(name) = lower(btrim(p_name));
  if pid is null then raise exception 'no_player'; end if;
  if (select count(*) from reset_requests where created_at > now() - interval '1 hour') >= 20 then raise exception 'too_fast'; end if;
  if (select count(*) from reset_requests where player_id = pid and created_at > now() - interval '1 day') >= 5 then raise exception 'too_fast'; end if;
  update reset_requests set status = 'replaced', decided_at = now() where player_id = pid and status = 'pending';
  c := lpad((floor(random() * 10000))::int::text, 4, '0');
  insert into reset_requests (player_id, new_hash, code) values (pid, crypt(p_pass, gen_salt('bf')), c);
  return json_build_object('name', pname, 'code', c);
end $$;

-- player: is my request approved yet?
create or replace function public.sld_reset_status(p_name text, p_code text)
returns text language plpgsql security definer set search_path = public as $$
declare r record;
begin
  select rr.status, rr.created_at into r from reset_requests rr join players p on p.id = rr.player_id
   where lower(p.name) = lower(btrim(p_name)) and rr.code = p_code order by rr.id desc limit 1;
  if not found then return 'unknown'; end if;
  if r.status = 'pending' and r.created_at < now() - interval '1 day' then return 'expired'; end if;
  return r.status;
end $$;

-- admin passphrase check: 5 wrong tries lock it for 15 minutes
create or replace function public.sld_admin_ok(p_pin text)
returns boolean language plpgsql security definer set search_path = public, extensions as $$
declare h text; f int; lk timestamptz;
begin
  select v into h from sld_admin where k = 'admin_pin';
  if h is null then raise exception 'admin_not_set'; end if;
  select v::timestamptz into lk from sld_admin where k = 'admin_lock';
  if lk is not null and lk > now() then raise exception 'admin_locked'; end if;
  if crypt(coalesce(p_pin,''), h) = h then
    delete from sld_admin where k in ('admin_fails', 'admin_lock');
    return true;
  end if;
  select v::int into f from sld_admin where k = 'admin_fails';
  f := coalesce(f, 0) + 1;
  if f >= 5 then
    insert into sld_admin (k, v) values ('admin_lock', (now() + interval '15 minutes')::text) on conflict (k) do update set v = excluded.v;
    delete from sld_admin where k = 'admin_fails';
  else
    insert into sld_admin (k, v) values ('admin_fails', f::text) on conflict (k) do update set v = excluded.v;
  end if;
  return false;
end $$;

-- admin: list open requests (last 24 hours)
create or replace function public.sld_admin_resets(p_pin text)
returns json language plpgsql security definer set search_path = public, extensions as $$
begin
  if not sld_admin_ok(p_pin) then return json_build_object('error', 'admin_wrong'); end if;
  return json_build_object('list', coalesce((select json_agg(x order by x.at desc) from (
    select rr.id, p.name, rr.code, rr.created_at as at from reset_requests rr join players p on p.id = rr.player_id
     where rr.status = 'pending' and rr.created_at > now() - interval '1 day') x), '[]'::json));
end $$;

-- admin: approve or reject one request (approving also logs the account out everywhere)
create or replace function public.sld_admin_decide(p_pin text, p_id bigint, p_ok boolean)
returns json language plpgsql security definer set search_path = public, extensions as $$
declare r record;
begin
  if not sld_admin_ok(p_pin) then return json_build_object('error', 'admin_wrong'); end if;
  select * into r from reset_requests where id = p_id and status = 'pending' and created_at > now() - interval '1 day';
  if not found then return json_build_object('error', 'not_found'); end if;
  if p_ok then
    update players set pass_hash = r.new_hash where id = r.player_id;
    delete from sessions where player_id = r.player_id;
  end if;
  update reset_requests set status = case when p_ok then 'approved' else 'rejected' end, decided_at = now() where id = p_id;
  return json_build_object('ok', true);
end $$;

-- SQL editor only: set the admin passphrase
create or replace function public.sld_set_admin_pin(p_pin text)
returns text language plpgsql security definer set search_path = public, extensions as $$
begin
  if char_length(coalesce(p_pin,'')) < 10 then raise exception 'pin_short'; end if;
  insert into sld_admin (k, v) values ('admin_pin', crypt(p_pin, gen_salt('bf'))) on conflict (k) do update set v = excluded.v;
  delete from sld_admin where k in ('admin_fails', 'admin_lock');
  return 'ok';
end $$;

-- SQL editor only: approve by name + code
create or replace function public.sld_reset_approve(p_name text, p_code text)
returns text language plpgsql security definer set search_path = public as $$
declare r record;
begin
  select rr.* into r from reset_requests rr join players p on p.id = rr.player_id
   where lower(p.name) = lower(btrim(p_name)) and rr.code = p_code and rr.status = 'pending' and rr.created_at > now() - interval '1 day'
   order by rr.id desc limit 1;
  if not found then return 'no open request with that name and code'; end if;
  update players set pass_hash = r.new_hash where id = r.player_id;
  delete from sessions where player_id = r.player_id;
  update reset_requests set status = 'approved', decided_at = now() where id = r.id;
  return 'approved';
end $$;

revoke all on function public.sld_admin_ok(text), public.sld_set_admin_pin(text), public.sld_reset_approve(text, text) from public, anon, authenticated;
revoke all on function public.sld_reset_request(text, text), public.sld_reset_status(text, text), public.sld_admin_resets(text), public.sld_admin_decide(text, bigint, boolean) from public;
grant execute on function public.sld_reset_request(text, text), public.sld_reset_status(text, text),
  public.sld_admin_resets(text), public.sld_admin_decide(text, bigint, boolean) to anon, authenticated;

-- ===== update 5 (Hochstapler Top 10) =====
-- SLD Jump update 5: separate Top 10 for the "Hochstapler" (High Stacker) climbing mode.
-- Run once in Supabase → SQL Editor. Safe to run again.

create table if not exists public.climb_scores (
  id bigint generated always as identity primary key,
  player_id bigint not null references public.players(id) on delete cascade,
  score int not null check (score between 0 and 1000000),
  height int, coins int, stomps int,
  created_at timestamptz not null default now()
);
create index if not exists climb_scores_player on public.climb_scores (player_id, score desc);
alter table public.climb_scores enable row level security;
revoke all on public.climb_scores from anon, authenticated;

-- a climb starts like a run (same runs table, marked loc = 'climb')
create or replace function public.sld_climb_start(p_token uuid)
returns uuid language plpgsql security definer set search_path = public as $$
declare pid bigint; rid uuid; last_at timestamptz;
begin
  select player_id into pid from sessions where token = p_token;
  if pid is null then raise exception 'bad_session'; end if;
  select max(started_at) into last_at from runs where player_id = pid;
  if last_at is not null and last_at > now() - interval '2 seconds' then raise exception 'too_fast'; end if;
  delete from runs where player_id = pid and started_at < now() - interval '2 days';
  insert into runs (player_id, loc) values (pid, 'climb') returning id into rid;
  return rid;
end $$;

-- Limits measured from a perfect bot: ~40 m/s climbing, Döner rocket ~150 m/s for 2.6 s.
-- score = height (m) + 10 per coin + 25 per monster. Limits are generous so real players are never blocked.
create or replace function public.sld_climb_submit(p_token uuid, p_run uuid, p_score int, p_height int, p_coins int, p_stomps int)
returns json language plpgsql security definer set search_path = public as $$
declare pid bigint; rn runs; el float; b int; last_at timestamptz;
        sc int := greatest(0, coalesce(p_score,0)); hm int := greatest(0, coalesce(p_height,0));
        co int := greatest(0, coalesce(p_coins,0)); stp int := greatest(0, coalesce(p_stomps,0));
begin
  select s.player_id into pid from sessions s where s.token = p_token;
  if pid is null then raise exception 'bad_session'; end if;
  select * into rn from runs where id = p_run for update;
  if rn.id is null or rn.player_id <> pid or rn.used or coalesce(rn.loc,'') <> 'climb' then raise exception 'rejected'; end if;
  select max(created_at) into last_at from climb_scores where player_id = pid;
  if last_at is not null and last_at > now() - interval '3 seconds' then raise exception 'too_fast'; end if;
  el := extract(epoch from (now() - rn.started_at));
  update runs set used = true where id = p_run;
  if el < 2 or el > 3 * 3600
     or hm > 80 * el + 600
     or co > 4 * el + 30
     or stp > el / 2 + 10
     or sc > hm + 10 * co + 25 * stp + 5 then
    raise exception 'rejected';
  end if;
  insert into climb_scores (player_id, score, height, coins, stomps) values (pid, sc, hm, co, stp);
  perform sld_mark_play(pid, least(el, 3600)::int);
  select max(score) into b from climb_scores where player_id = pid;
  return json_build_object('best', b);
end $$;

create or replace function public.sld_climb_top(p_limit int default 10)
returns table (name text, best int, height int, games bigint)
language sql security definer set search_path = public as $$
  select p.name, max(c.score)::int as best, max(c.height)::int as height, count(*) as games
  from climb_scores c join players p on p.id = c.player_id
  group by p.id, p.name
  order by best desc, min(c.created_at) asc
  limit least(greatest(coalesce(p_limit,10),1), 50);
$$;

revoke all on function public.sld_climb_start(uuid) from public;
revoke all on function public.sld_climb_submit(uuid, uuid, int, int, int, int) from public;
revoke all on function public.sld_climb_top(int) from public;
grant execute on function public.sld_climb_start(uuid) to anon, authenticated;
grant execute on function public.sld_climb_submit(uuid, uuid, int, int, int, int) to anon, authenticated;
grant execute on function public.sld_climb_top(int) to anon, authenticated;


-- SLD Jump update 6: separate Top 10 for the "3D-Sprint" mode (seen from behind, all locations).
-- Run once in Supabase → SQL Editor. Safe to run again. Does not touch any existing table or score.

create table if not exists public.sprint_scores (
  id bigint generated always as identity primary key,
  player_id bigint not null references public.players(id) on delete cascade,
  score int not null check (score between 0 and 1000000),
  dist int, coins int,
  created_at timestamptz not null default now()
);
create index if not exists sprint_scores_player on public.sprint_scores (player_id, score desc);
alter table public.sprint_scores enable row level security;
revoke all on public.sprint_scores from anon, authenticated;

-- a sprint starts like a run (same runs table, marked loc = 'sprint')
create or replace function public.sld_sprint_start(p_token uuid)
returns uuid language plpgsql security definer set search_path = public as $$
declare pid bigint; rid uuid; last_at timestamptz;
begin
  select player_id into pid from sessions where token = p_token;
  if pid is null then raise exception 'bad_session'; end if;
  select max(started_at) into last_at from runs where player_id = pid;
  if last_at is not null and last_at > now() - interval '2 seconds' then raise exception 'too_fast'; end if;
  delete from runs where player_id = pid and started_at < now() - interval '2 days';
  insert into runs (player_id, loc) values (pid, 'sprint') returning id into rid;
  return rid;
end $$;

-- Limits measured from a perfect bot: top speed 27 m/s (31 with Döner-Power), about 2 coins per second
-- (up to 11/s for a few seconds with the drone). score = distance/2 + 5 per coin + bonus (smashing,
-- power-ups). Limits are generous so real players are never blocked, cheated numbers are.
create or replace function public.sld_sprint_submit(p_token uuid, p_run uuid, p_score int, p_dist int, p_coins int, p_bonus int)
returns json language plpgsql security definer set search_path = public as $$
declare pid bigint; rn runs; el float; b int; last_at timestamptz;
        sc int := greatest(0, coalesce(p_score,0)); dm int := greatest(0, coalesce(p_dist,0));
        co int := greatest(0, coalesce(p_coins,0)); bo int := greatest(0, coalesce(p_bonus,0));
begin
  select s.player_id into pid from sessions s where s.token = p_token;
  if pid is null then raise exception 'bad_session'; end if;
  select * into rn from runs where id = p_run for update;
  if rn.id is null or rn.player_id <> pid or rn.used or coalesce(rn.loc,'') <> 'sprint' then raise exception 'rejected'; end if;
  select max(created_at) into last_at from sprint_scores where player_id = pid;
  if last_at is not null and last_at > now() - interval '3 seconds' then raise exception 'too_fast'; end if;
  el := extract(epoch from (now() - rn.started_at));
  update runs set used = true where id = p_run;
  if el < 2 or el > 3 * 3600
     or dm > 34 * el + 150
     or co > 4 * el + 60
     or bo > 3 * el + 200
     or sc > dm / 2 + 5 * co + bo + 5 then
    raise exception 'rejected';
  end if;
  insert into sprint_scores (player_id, score, dist, coins) values (pid, sc, dm, co);
  perform sld_mark_play(pid, least(el, 3600)::int);
  select max(score) into b from sprint_scores where player_id = pid;
  return json_build_object('best', b);
end $$;

create or replace function public.sld_sprint_top(p_limit int default 10)
returns table (name text, best int, dist int, games bigint)
language sql security definer set search_path = public as $$
  select p.name, max(c.score)::int as best, max(c.dist)::int as dist, count(*) as games
  from sprint_scores c join players p on p.id = c.player_id
  group by p.id, p.name
  order by best desc, min(c.created_at) asc
  limit least(greatest(coalesce(p_limit,10),1), 50);
$$;

revoke all on function public.sld_sprint_start(uuid) from public;
revoke all on function public.sld_sprint_submit(uuid, uuid, int, int, int, int) from public;
revoke all on function public.sld_sprint_top(int) from public;
grant execute on function public.sld_sprint_start(uuid) to anon, authenticated;
grant execute on function public.sld_sprint_submit(uuid, uuid, int, int, int, int) to anon, authenticated;
grant execute on function public.sld_sprint_top(int) to anon, authenticated;


-- SLD Jump update 7: "Show all" in the Top 10 lists.
-- Lets the game load every player instead of max 50. Run once in Supabase → SQL Editor. Safe to run again.
-- Only the list functions change; no table, player or score is touched.

create or replace function public.sld_top(p_limit int default 10)
returns table (name text, best int, games bigint)
language sql security definer set search_path = public as $$
  select p.name, max(s.score)::int as best, count(*) as games
  from scores s join players p on p.id = s.player_id
  group by p.id, p.name
  order by best desc, min(s.created_at) asc
  limit least(greatest(coalesce(p_limit,10),1), 1000);
$$;

create or replace function public.sld_top_loc(p_loc text, p_limit int default 10)
returns table (name text, best int, games bigint)
language sql security definer set search_path = public as $$
  select p.name, max(s.score)::int as best, count(*) as games
  from scores s join players p on p.id = s.player_id
  where s.loc = p_loc
  group by p.id, p.name
  order by best desc, min(s.created_at) asc
  limit least(greatest(coalesce(p_limit,10),1), 1000);
$$;

create or replace function public.sld_rank_top(p_limit int default 10)
returns table (name text, rating int, wins int, losses int)
language sql security definer set search_path = public as $$
  select name, rating, wins, losses from players where wins + losses > 0
  order by rating desc, wins desc limit least(greatest(coalesce(p_limit,10),1), 1000);
$$;

create or replace function public.sld_climb_top(p_limit int default 10)
returns table (name text, best int, height int, games bigint)
language sql security definer set search_path = public as $$
  select p.name, max(c.score)::int as best, max(c.height)::int as height, count(*) as games
  from climb_scores c join players p on p.id = c.player_id
  group by p.id, p.name
  order by best desc, min(c.created_at) asc
  limit least(greatest(coalesce(p_limit,10),1), 1000);
$$;

create or replace function public.sld_sprint_top(p_limit int default 10)
returns table (name text, best int, dist int, games bigint)
language sql security definer set search_path = public as $$
  select p.name, max(c.score)::int as best, max(c.dist)::int as dist, count(*) as games
  from sprint_scores c join players p on p.id = c.player_id
  group by p.id, p.name
  order by best desc, min(c.created_at) asc
  limit least(greatest(coalesce(p_limit,10),1), 1000);
$$;

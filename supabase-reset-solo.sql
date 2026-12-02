-- SLD Jump: start a new solo season (Top 10 reset) + small score-limit update for tricks.
-- Keeps every account, password, duel result, duel points, medals, streaks and play time.
-- Before clearing, all solo scores are copied into an archive table (scores_archive_2026_12),
-- so nothing is truly lost.

create table if not exists public.scores_archive_2026_12 as select * from public.scores;
alter table public.scores_archive_2026_12 enable row level security;
revoke all on public.scores_archive_2026_12 from anon, authenticated;

delete from public.scores;                        -- clears the solo Top 10 (all maps, Messe, Lager)
delete from public.runs;                          -- old anti-cheat run tickets
delete from public.news where kind = 'record';    -- old "new solo record" news
insert into public.news (kind, a) values ('season', 'SLD');

-- Score limits slightly higher, because tricks now give extra points (still far below anything faked).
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

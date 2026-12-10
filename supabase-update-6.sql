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

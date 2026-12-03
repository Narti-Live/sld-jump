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

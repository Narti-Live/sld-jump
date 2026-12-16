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

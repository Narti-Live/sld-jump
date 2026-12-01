-- SLD Jump: accounts + Top 10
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

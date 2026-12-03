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

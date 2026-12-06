-- MVP 0 — Foundations
-- Extensions needed by later MVPs plus the public healthcheck RPC.

create extension if not exists pgcrypto with schema extensions;
create extension if not exists pg_cron with schema extensions;
create extension if not exists pg_net with schema extensions;

-- Trivial public healthcheck. No business data is exposed here.
create or replace function public.ping()
returns text
language sql
immutable
security definer
set search_path = ''
as $$
  select 'pong'::text;
$$;

comment on function public.ping() is
  'Public healthcheck RPC. Returns the literal pong. Used to verify client connectivity.';

-- RPCs are not public by default. `ping` is the one intentionally-public function.
revoke all on function public.ping() from public;
grant execute on function public.ping() to anon, authenticated, service_role;

-- MVP 0 — global RLS invariant + ping smoke test.
--
-- The global assertion is intentionally table-agnostic: every future migration
-- that adds a table to `public` must enable RLS or this test fails.

begin;

select plan(2);

select is_empty(
  $$
    select c.relname
    from pg_class c
    join pg_namespace n on n.oid = c.relnamespace
    where n.nspname = 'public'
      and c.relkind = 'r'
      and not c.relrowsecurity
    order by c.relname
  $$,
  'every table in public has row level security enabled'
);

select is(
  public.ping(),
  'pong',
  'public.ping() returns pong'
);

select * from finish();

rollback;

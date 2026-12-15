-- MVP 6 — transparency RPC invariants (grants, invoker mode, feed index).
-- (Pagination/totals/permission flows are exercised in tests/mvp6.test.ts.)

begin;

select plan(6);

select ok(
  (select count(*) = 3
   from pg_catalog.pg_proc as p
   join pg_catalog.pg_namespace as n on n.oid = p.pronamespace
   where n.nspname = 'public'
     and p.proname in ('activity_feed', 'member_statement', 'ledger_export')
     and not p.prosecdef
     and 'search_path=""' = any(p.proconfig)),
  'MVP 6 RPCs are SECURITY INVOKER with empty search_path'
);

select ok(
  has_function_privilege('authenticated', 'public.activity_feed(uuid,timestamptz,uuid,integer)', 'EXECUTE')
    and has_function_privilege('authenticated', 'public.member_statement(uuid)', 'EXECUTE')
    and has_function_privilege('authenticated', 'public.ledger_export(uuid)', 'EXECUTE')
    and not has_function_privilege('anon', 'public.activity_feed(uuid,timestamptz,uuid,integer)', 'EXECUTE')
    and not has_function_privilege('anon', 'public.member_statement(uuid)', 'EXECUTE')
    and not has_function_privilege('anon', 'public.ledger_export(uuid)', 'EXECUTE')
    and not has_function_privilege('service_role', 'public.activity_feed(uuid,timestamptz,uuid,integer)', 'EXECUTE')
    and not has_function_privilege('service_role', 'public.member_statement(uuid)', 'EXECUTE')
    and not has_function_privilege('service_role', 'public.ledger_export(uuid)', 'EXECUTE'),
  'MVP 6 RPC execution is granted only to authenticated'
);

select ok(
  exists (select 1 from pg_catalog.pg_indexes where schemaname = 'public' and indexname = 'activity_events_feed_idx'),
  'keyset feed index exists'
);

select ok(
  exists (select 1 from pg_catalog.pg_proc p join pg_catalog.pg_namespace n on n.oid = p.pronamespace
          where n.nspname = 'public' and p.proname = 'activity_feed'
            and pg_catalog.pg_get_function_arguments(p.oid) like '%p_before_created_at%'),
  'activity_feed accepts a keyset cursor'
);

select ok(
  (select bool_and(c.relrowsecurity)
   from pg_catalog.pg_class as c
   where c.oid = 'public.activity_events'::regclass),
  'activity_events still has RLS enabled (feed relies on it)'
);

select ok(
  exists (select 1 from pg_catalog.pg_constraint where conrelid = 'public.activity_events'::regclass
          and pg_catalog.pg_get_constraintdef(oid) like '%contribution_confirmed%'),
  'payment events are part of the feed registry'
);

select * from finish();

rollback;

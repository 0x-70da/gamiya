-- MVP 4 — contribution tracking schema, grants, and view invariants.
-- (State-machine transitions are exercised end-to-end in tests/mvp4.test.ts.)

begin;

select plan(14);

select has_column('public', 'contributions', 'claimed_at', 'contributions track when a payment was claimed');
select has_column('public', 'contributions', 'confirmed_at', 'contributions track when a payment was confirmed');
select has_column('public', 'contributions', 'confirmed_by', 'contributions track who confirmed receipt');
select has_column('public', 'contributions', 'rejected_at', 'contributions track when a claim was rejected');
select has_column('public', 'contributions', 'reject_reason', 'contributions retain the rejection reason');

select ok(
  exists (
    select 1 from pg_catalog.pg_class as c
    where c.oid = 'public.contribution_status'::regclass
      and 'security_invoker=true' = any(c.reloptions)
  ),
  'contribution_status view uses security_invoker so RLS applies to the caller'
);

select ok(
  not has_table_privilege('anon', 'public.contribution_status', 'SELECT')
    and has_table_privilege('authenticated', 'public.contribution_status', 'SELECT'),
  'contribution_status is readable only by authenticated members'
);

select ok(
  exists (select 1 from pg_catalog.pg_indexes where schemaname = 'public' and indexname = 'contributions_round_status_idx')
    and exists (select 1 from pg_catalog.pg_indexes where schemaname = 'public' and indexname = 'contributions_user_status_idx')
    and exists (select 1 from pg_catalog.pg_indexes where schemaname = 'public' and indexname = 'contributions_confirmed_by_idx'),
  'round/user status and confirmer foreign key are indexed'
);

select ok(
  (select count(*) = 3
   from pg_catalog.pg_proc as p
   join pg_catalog.pg_namespace as n on n.oid = p.pronamespace
   where n.nspname = 'public'
     and p.proname in ('claim_contribution', 'confirm_contribution', 'reject_contribution')
     and p.prosecdef
     and 'search_path=""' = any(p.proconfig)),
  'MVP 4 mutation RPCs are SECURITY DEFINER with empty search_path'
);

select ok(
  not exists (
    select 1 from pg_catalog.pg_proc as p
    join pg_catalog.pg_namespace as n on n.oid = p.pronamespace
    where n.nspname = 'public' and p.proname = 'my_dues' and p.prosecdef
  )
    and exists (
      select 1 from pg_catalog.pg_proc as p
      join pg_catalog.pg_namespace as n on n.oid = p.pronamespace
      where n.nspname = 'public' and p.proname = 'my_dues'
        and 'search_path=""' = any(p.proconfig)
    ),
  'my_dues runs with caller rights (security invoker) and empty search_path'
);

select ok(
  has_function_privilege('authenticated', 'public.claim_contribution(uuid)', 'EXECUTE')
    and has_function_privilege('authenticated', 'public.confirm_contribution(uuid)', 'EXECUTE')
    and has_function_privilege('authenticated', 'public.reject_contribution(uuid,text)', 'EXECUTE')
    and has_function_privilege('authenticated', 'public.my_dues()', 'EXECUTE')
    and not has_function_privilege('anon', 'public.claim_contribution(uuid)', 'EXECUTE')
    and not has_function_privilege('anon', 'public.confirm_contribution(uuid)', 'EXECUTE')
    and not has_function_privilege('anon', 'public.reject_contribution(uuid,text)', 'EXECUTE')
    and not has_function_privilege('anon', 'public.my_dues()', 'EXECUTE')
    and not has_function_privilege('service_role', 'public.claim_contribution(uuid)', 'EXECUTE')
    and not has_function_privilege('service_role', 'public.confirm_contribution(uuid)', 'EXECUTE')
    and not has_function_privilege('service_role', 'public.reject_contribution(uuid,text)', 'EXECUTE')
    and not has_function_privilege('service_role', 'public.my_dues()', 'EXECUTE'),
  'MVP 4 RPC execution is granted only to authenticated'
);

select ok(
  exists (select 1 from pg_catalog.pg_constraint where conrelid = 'public.contributions'::regclass and pg_catalog.pg_get_constraintdef(oid) like '%claimed%')
    and exists (select 1 from pg_catalog.pg_constraint where conrelid = 'public.contributions'::regclass and pg_catalog.pg_get_constraintdef(oid) ~* 'confirmed_by is not null'),
  'claimed/confirmed state consistency is constrained'
);

select ok(
  exists (select 1 from pg_catalog.pg_publication_tables where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'rounds')
    and exists (select 1 from pg_catalog.pg_publication_tables where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'contributions'),
  'rounds and contributions are published for Realtime'
);

select ok(
  exists (select 1 from pg_catalog.pg_constraint where conrelid = 'public.activity_events'::regclass and pg_catalog.pg_get_constraintdef(oid) like '%contribution_claimed%')
    and exists (select 1 from pg_catalog.pg_constraint where conrelid = 'public.activity_events'::regclass and pg_catalog.pg_get_constraintdef(oid) like '%round_completed%')
    and exists (select 1 from pg_catalog.pg_constraint where conrelid = 'public.activity_events'::regclass and pg_catalog.pg_get_constraintdef(oid) like '%gamiya_completed%'),
  'claim, confirmation, and progression events are in the activity registry'
);

select * from finish();

rollback;

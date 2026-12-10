-- MVP 2 — schema security and RPC contract checks.

begin;

select plan(22);

select has_table('public', 'gamiyas', 'gamiyas table exists');
select has_table('public', 'memberships', 'memberships table exists');
select has_table('public', 'invites', 'invites table exists');
select has_table('public', 'activity_events', 'activity_events table exists');

select ok(
  (select bool_and(c.relrowsecurity)
   from pg_catalog.pg_class as c
   where c.oid in (
     'public.gamiyas'::regclass,
     'public.memberships'::regclass,
     'public.invites'::regclass,
     'public.activity_events'::regclass
   )),
  'RLS is enabled on every MVP 2 table'
);

select ok(
  not has_table_privilege('anon', 'public.gamiyas', 'SELECT')
    and not has_table_privilege('anon', 'public.memberships', 'SELECT')
    and not has_table_privilege('anon', 'public.invites', 'SELECT')
    and not has_table_privilege('anon', 'public.activity_events', 'SELECT'),
  'anon cannot read MVP 2 tables'
);

select ok(
  has_table_privilege('authenticated', 'public.gamiyas', 'SELECT')
    and has_table_privilege('authenticated', 'public.memberships', 'SELECT')
    and has_table_privilege('authenticated', 'public.invites', 'SELECT')
    and has_table_privilege('authenticated', 'public.activity_events', 'SELECT'),
  'authenticated has table read grants'
);

select ok(
  not has_table_privilege('authenticated', 'public.gamiyas', 'INSERT')
    and not has_table_privilege('authenticated', 'public.gamiyas', 'UPDATE')
    and not has_table_privilege('authenticated', 'public.gamiyas', 'DELETE')
    and not has_table_privilege('authenticated', 'public.memberships', 'INSERT')
    and not has_table_privilege('authenticated', 'public.memberships', 'UPDATE')
    and not has_table_privilege('authenticated', 'public.memberships', 'DELETE')
    and not has_table_privilege('authenticated', 'public.invites', 'INSERT')
    and not has_table_privilege('authenticated', 'public.invites', 'UPDATE')
    and not has_table_privilege('authenticated', 'public.invites', 'DELETE')
    and not has_table_privilege('authenticated', 'public.activity_events', 'INSERT')
    and not has_table_privilege('authenticated', 'public.activity_events', 'UPDATE')
    and not has_table_privilege('authenticated', 'public.activity_events', 'DELETE'),
  'authenticated cannot directly mutate business tables'
);

select ok(
  has_table_privilege('service_role', 'public.gamiyas', 'DELETE')
    and has_table_privilege('service_role', 'public.gamiyas', 'SELECT')
    and not has_table_privilege('service_role', 'public.gamiyas', 'INSERT')
    and not has_table_privilege('service_role', 'public.gamiyas', 'UPDATE')
    and not has_table_privilege('service_role', 'public.memberships', 'INSERT')
    and not has_table_privilege('service_role', 'public.memberships', 'UPDATE')
    and not has_table_privilege('service_role', 'public.memberships', 'DELETE')
    and not has_table_privilege('service_role', 'public.invites', 'INSERT')
    and not has_table_privilege('service_role', 'public.invites', 'UPDATE')
    and not has_table_privilege('service_role', 'public.invites', 'DELETE')
    and not has_table_privilege('service_role', 'public.activity_events', 'INSERT')
    and not has_table_privilege('service_role', 'public.activity_events', 'UPDATE')
    and not has_table_privilege('service_role', 'public.activity_events', 'DELETE'),
  'service_role can delete test-owned gamiyas for cleanup only'
);

select ok(
  exists (select 1 from pg_catalog.pg_indexes where schemaname = 'public' and indexname = 'gamiyas_organizer_id_idx')
    and exists (select 1 from pg_catalog.pg_indexes where schemaname = 'public' and indexname = 'memberships_user_id_idx')
    and exists (select 1 from pg_catalog.pg_indexes where schemaname = 'public' and indexname = 'invites_gamiya_id_idx')
    and exists (select 1 from pg_catalog.pg_indexes where schemaname = 'public' and indexname = 'invites_created_by_idx')
    and exists (select 1 from pg_catalog.pg_indexes where schemaname = 'public' and indexname = 'activity_events_actor_id_idx'),
  'foreign-key columns have supporting indexes'
);

select ok(
  exists (
    select 1 from pg_catalog.pg_publication_tables
    where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'memberships'
  ),
  'memberships is published for Realtime'
);

select ok(
  (select count(*) = 8
   from pg_catalog.pg_proc as p
   join pg_catalog.pg_namespace as n on n.oid = p.pronamespace
   where n.nspname = 'public'
     and p.proname in (
       'create_gamiya', 'update_gamiya_draft', 'create_invite', 'revoke_invite',
       'join_gamiya', 'leave_gamiya', 'remove_member', 'cancel_gamiya'
     )
     and p.prosecdef
     and 'search_path=""' = any(p.proconfig)),
  'all public MVP 2 RPCs are SECURITY DEFINER with empty search_path'
);

select ok(
  (select count(*) = 8
   from pg_catalog.pg_proc as p
   join pg_catalog.pg_namespace as n on n.oid = p.pronamespace
   where n.nspname = 'public'
     and p.proname in (
       'create_gamiya', 'update_gamiya_draft', 'create_invite', 'revoke_invite',
       'join_gamiya', 'leave_gamiya', 'remove_member', 'cancel_gamiya'
     )
     and has_function_privilege('authenticated', p.oid, 'EXECUTE')
     and not has_function_privilege('anon', p.oid, 'EXECUTE')
     and not has_function_privilege('service_role', p.oid, 'EXECUTE')),
  'RPC execution is explicitly granted only to authenticated'
);

select ok(
  not has_function_privilege('anon', 'private.create_invite_impl(uuid,timestamp with time zone,timestamp with time zone)', 'EXECUTE')
    and not has_function_privilege('authenticated', 'private.create_invite_impl(uuid,timestamp with time zone,timestamp with time zone)', 'EXECUTE')
    and not has_function_privilege('anon', 'private.join_gamiya_impl(text,timestamp with time zone)', 'EXECUTE')
    and not has_function_privilege('authenticated', 'private.join_gamiya_impl(text,timestamp with time zone)', 'EXECUTE'),
  'clock-injectable implementation helpers are not callable by API roles'
);

select ok(
  (select polroles = array[(select oid from pg_catalog.pg_roles where rolname = 'authenticated')]
   from pg_catalog.pg_policy where polrelid = 'public.gamiyas'::regclass and polname = 'Gamiya members can read their gamiyas')
  and (select polroles = array[(select oid from pg_catalog.pg_roles where rolname = 'authenticated')]
   from pg_catalog.pg_policy where polrelid = 'public.memberships'::regclass and polname = 'Gamiya members can read memberships')
  and (select polroles = array[(select oid from pg_catalog.pg_roles where rolname = 'authenticated')]
   from pg_catalog.pg_policy where polrelid = 'public.invites'::regclass and polname = 'Organizers can read their invites'),
  'read policies are scoped to authenticated'
);

select ok(
  exists (select 1 from pg_catalog.pg_constraint where conrelid = 'public.gamiyas'::regclass and contype = 'c')
    and exists (select 1 from pg_catalog.pg_constraint where conrelid = 'public.memberships'::regclass and contype = 'p')
    and exists (select 1 from pg_catalog.pg_constraint where conrelid = 'public.invites'::regclass and contype = 'u'),
  'core uniqueness and check constraints exist'
);

select ok(
  exists (select 1 from pg_catalog.pg_constraint where conrelid = 'public.gamiyas'::regclass and pg_catalog.pg_get_constraintdef(oid) like '%contribution_amount > 0%'),
  'contribution amount must be positive integer piasters'
);

select ok(
  exists (select 1 from pg_catalog.pg_constraint where conrelid = 'public.gamiyas'::regclass and pg_catalog.pg_get_constraintdef(oid) like '%max_members%'),
  'gamiya member capacity has a database constraint'
);

select ok(
  exists (
    select 1 from pg_catalog.pg_policy
    where polrelid = 'public.profiles'::regclass
      and polname = 'Users can read their own profile'
      and pg_catalog.pg_get_expr(polqual, polrelid) like '%shares_gamiya_with%'
  ),
  'combined profile policy grants self and co-member reads'
);

select ok(
  not has_table_privilege('authenticated', 'public.activity_events', 'UPDATE')
    and not has_table_privilege('authenticated', 'public.activity_events', 'DELETE'),
  'activity events are append-only for API clients'
);

select ok(
  (select count(*) = 1
   from pg_catalog.pg_policy
   where polrelid = 'public.profiles'::regclass
     and polcmd = 'r'
     and polroles = array[(select oid from pg_catalog.pg_roles where rolname = 'authenticated')])
    and exists (select 1 from pg_catalog.pg_policy where polrelid = 'public.activity_events'::regclass and polcmd = 'r'),
  'profile and activity read policies are installed'
);

select ok(
  exists (select 1 from pg_catalog.pg_indexes where schemaname = 'public' and indexname = 'memberships_one_organizer_per_gamiya_idx'),
  'each gamiya can have at most one organizer membership'
);

select * from finish();

rollback;

-- MVP 3 — schedule dates, access, and RPC contract.

begin;

select plan(23);

select has_table('public', 'rounds', 'rounds table exists');
select has_table('public', 'contributions', 'contributions table exists');
select has_table('public', 'draw_records', 'draw records table exists');

select ok(
  (select bool_and(c.relrowsecurity)
   from pg_catalog.pg_class as c
   where c.oid in (
     'public.rounds'::regclass,
     'public.contributions'::regclass,
     'public.draw_records'::regclass
   )),
  'RLS is enabled on every MVP 3 table'
);

select ok(
  not has_table_privilege('anon', 'public.rounds', 'SELECT')
    and not has_table_privilege('anon', 'public.contributions', 'SELECT')
    and not has_table_privilege('anon', 'public.draw_records', 'SELECT'),
  'anon cannot read MVP 3 tables'
);

select ok(
  has_table_privilege('authenticated', 'public.rounds', 'SELECT')
    and has_table_privilege('authenticated', 'public.contributions', 'SELECT')
    and has_table_privilege('authenticated', 'public.draw_records', 'SELECT'),
  'authenticated has read grants for MVP 3 tables'
);

select ok(
  not has_table_privilege('authenticated', 'public.rounds', 'INSERT')
    and not has_table_privilege('authenticated', 'public.rounds', 'UPDATE')
    and not has_table_privilege('authenticated', 'public.rounds', 'DELETE')
    and not has_table_privilege('authenticated', 'public.contributions', 'INSERT')
    and not has_table_privilege('authenticated', 'public.contributions', 'UPDATE')
    and not has_table_privilege('authenticated', 'public.contributions', 'DELETE')
    and not has_table_privilege('authenticated', 'public.draw_records', 'INSERT')
    and not has_table_privilege('authenticated', 'public.draw_records', 'UPDATE')
    and not has_table_privilege('authenticated', 'public.draw_records', 'DELETE'),
  'authenticated cannot directly mutate schedule or draw tables'
);

select ok(
  has_table_privilege('service_role', 'public.rounds', 'SELECT')
    and has_table_privilege('service_role', 'public.rounds', 'DELETE')
    and has_table_privilege('service_role', 'public.contributions', 'SELECT')
    and has_table_privilege('service_role', 'public.contributions', 'DELETE')
    and has_table_privilege('service_role', 'public.draw_records', 'SELECT')
    and has_table_privilege('service_role', 'public.draw_records', 'DELETE')
    and not has_table_privilege('service_role', 'public.rounds', 'INSERT')
    and not has_table_privilege('service_role', 'public.rounds', 'UPDATE'),
  'service role has only read and test cleanup access on child tables'
);

select ok(
  exists (select 1 from pg_catalog.pg_indexes where schemaname = 'public' and indexname = 'rounds_gamiya_due_date_idx')
    and exists (select 1 from pg_catalog.pg_indexes where schemaname = 'public' and indexname = 'contributions_gamiya_round_idx')
    and exists (select 1 from pg_catalog.pg_indexes where schemaname = 'public' and indexname = 'contributions_gamiya_user_idx')
    and exists (select 1 from pg_catalog.pg_indexes where schemaname = 'public' and indexname = 'memberships_gamiya_payout_position_idx'),
  'RLS, lookup and foreign-key columns have supporting indexes'
);

select ok(
  (select count(*) = 2
   from pg_catalog.pg_proc as p
   join pg_catalog.pg_namespace as n on n.oid = p.pronamespace
   where n.nspname = 'public'
     and p.proname in ('reorder_payout', 'start_gamiya')
     and p.prosecdef
     and 'search_path=""' = any(p.proconfig)),
  'public MVP 3 RPCs are SECURITY DEFINER with empty search_path'
);

select ok(
  has_function_privilege('authenticated', 'public.reorder_payout(uuid,uuid[])', 'EXECUTE')
    and has_function_privilege('authenticated', 'public.start_gamiya(uuid)', 'EXECUTE')
    and not has_function_privilege('anon', 'public.reorder_payout(uuid,uuid[])', 'EXECUTE')
    and not has_function_privilege('anon', 'public.start_gamiya(uuid)', 'EXECUTE')
    and not has_function_privilege('service_role', 'public.reorder_payout(uuid,uuid[])', 'EXECUTE')
    and not has_function_privilege('service_role', 'public.start_gamiya(uuid)', 'EXECUTE'),
  'MVP 3 RPC execution is explicitly granted only to authenticated'
);

select ok(
  not has_function_privilege('anon', 'private.compute_due_dates(date,text,integer)', 'EXECUTE')
    and not has_function_privilege('authenticated', 'private.compute_due_dates(date,text,integer)', 'EXECUTE'),
  'due-date helper is not callable by API roles'
);

select ok(
  (select count(*) = 3
   from pg_catalog.pg_policy
   where polrelid in (
     'public.rounds'::regclass,
     'public.contributions'::regclass,
     'public.draw_records'::regclass
   ) and polcmd = 'r'
     and polroles = array[(select oid from pg_catalog.pg_roles where rolname = 'authenticated')]),
  'each MVP 3 table has a SELECT policy scoped to authenticated members'
);

select is(
  private.compute_due_dates(date '2027-01-15', 'weekly', 1),
  date '2027-01-15',
  'weekly schedule begins on the selected start date'
);
select is(
  private.compute_due_dates(date '2027-01-15', 'weekly', 3),
  date '2027-01-29',
  'weekly schedule adds whole calendar weeks'
);
select is(
  private.compute_due_dates(date '2027-01-15', 'biweekly', 2),
  date '2027-01-29',
  'biweekly schedule adds two calendar weeks'
);
select is(
  private.compute_due_dates(date '2027-01-31', 'monthly', 2),
  date '2027-02-28',
  'monthly schedule clamps January month-end to February month-end'
);
select is(
  private.compute_due_dates(date '2027-01-31', 'monthly', 3),
  date '2027-03-31',
  'monthly dates are computed from the start date rather than chained'
);
select is(
  private.compute_due_dates(date '2024-02-29', 'monthly', 13),
  date '2025-02-28',
  'leap-day monthly schedules remain calendar dates'
);
select is(
  private.compute_due_dates(date '2027-04-29', 'weekly', 2),
  date '2027-05-06',
  'weekly due dates crossing Cairo DST remain unchanged calendar dates'
);
select is(
  private.compute_due_dates(date '2027-01-01', 'invalid', 2),
  null::date,
  'unsupported frequency has no due date'
);

select ok(
  exists (select 1 from pg_catalog.pg_constraint where conrelid = 'public.rounds'::regclass and contype = 'u')
    and exists (select 1 from pg_catalog.pg_constraint where conrelid = 'public.contributions'::regclass and pg_catalog.pg_get_constraintdef(oid) like '%amount > 0%')
    and exists (select 1 from pg_catalog.pg_constraint where conrelid = 'public.draw_records'::regclass and pg_catalog.pg_get_constraintdef(oid) like '%octet_length%'),
  'round uniqueness, positive piaster amounts, and secure seed length are constrained'
);

select ok(
  exists (select 1 from pg_catalog.pg_constraint where conrelid = 'public.activity_events'::regclass and pg_catalog.pg_get_constraintdef(oid) like '%gamiya_started%')
    and exists (select 1 from pg_catalog.pg_constraint where conrelid = 'public.activity_events'::regclass and pg_catalog.pg_get_constraintdef(oid) like '%random_draw_generated%')
    and exists (select 1 from pg_catalog.pg_constraint where conrelid = 'public.activity_events'::regclass and pg_catalog.pg_get_constraintdef(oid) like '%payout_order_updated%'),
  'start, draw, and order actions are included in the activity event registry'
);

select * from finish();

rollback;

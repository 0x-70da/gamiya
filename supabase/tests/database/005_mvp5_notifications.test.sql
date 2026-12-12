-- MVP 5 — notification tables, grants, triggers, and reminder scheduling invariants.
-- (End-to-end notification flows are exercised in tests/mvp5.test.ts.)

begin;

select plan(16);

select has_table('public', 'device_tokens', 'device_tokens table exists');
select has_table('public', 'notifications', 'notifications table exists');
select has_table('public', 'notification_preferences', 'notification_preferences table exists');

select ok(
  (select bool_and(c.relrowsecurity)
   from pg_catalog.pg_class as c
   where c.oid in (
     'public.device_tokens'::regclass,
     'public.notifications'::regclass,
     'public.notification_preferences'::regclass
   )),
  'RLS is enabled on every MVP 5 table'
);

select ok(
  not has_table_privilege('anon', 'public.device_tokens', 'SELECT')
    and not has_table_privilege('anon', 'public.notifications', 'SELECT')
    and not has_table_privilege('anon', 'public.notification_preferences', 'SELECT'),
  'anon cannot read MVP 5 tables'
);

select ok(
  has_table_privilege('authenticated', 'public.device_tokens', 'SELECT')
    and has_table_privilege('authenticated', 'public.notifications', 'SELECT')
    and has_table_privilege('authenticated', 'public.notification_preferences', 'SELECT'),
  'authenticated has read grants on MVP 5 tables'
);

select ok(
  not has_table_privilege('authenticated', 'public.device_tokens', 'INSERT')
    and not has_table_privilege('authenticated', 'public.device_tokens', 'UPDATE')
    and not has_table_privilege('authenticated', 'public.device_tokens', 'DELETE')
    and not has_table_privilege('authenticated', 'public.notifications', 'INSERT')
    and not has_table_privilege('authenticated', 'public.notifications', 'UPDATE')
    and not has_table_privilege('authenticated', 'public.notifications', 'DELETE')
    and not has_table_privilege('authenticated', 'public.notification_preferences', 'INSERT')
    and not has_table_privilege('authenticated', 'public.notification_preferences', 'UPDATE')
    and not has_table_privilege('authenticated', 'public.notification_preferences', 'DELETE'),
  'authenticated cannot directly mutate MVP 5 tables'
);

select ok(
  has_table_privilege('service_role', 'public.device_tokens', 'SELECT')
    and has_table_privilege('service_role', 'public.device_tokens', 'DELETE')
    and has_table_privilege('service_role', 'public.notifications', 'UPDATE'),
  'service role can read tokens and update delivery state for the Edge Function'
);

select ok(
  exists (select 1 from pg_catalog.pg_indexes where schemaname = 'public' and indexname = 'device_tokens_user_idx')
    and exists (select 1 from pg_catalog.pg_indexes where schemaname = 'public' and indexname = 'notifications_user_created_idx')
    and exists (select 1 from pg_catalog.pg_indexes where schemaname = 'public' and indexname = 'notifications_pending_idx')
    and exists (select 1 from pg_catalog.pg_indexes where schemaname = 'public' and indexname = 'notifications_gamiya_idx'),
  'token and notification lookup columns are indexed'
);

select ok(
  (select count(*) = 5
   from pg_catalog.pg_proc as p
   join pg_catalog.pg_namespace as n on n.oid = p.pronamespace
   where n.nspname = 'public'
     and p.proname in (
       'register_device_token', 'unregister_device_token',
       'mark_notification_read', 'set_notification_preferences',
       'enqueue_due_reminders'
     )
     and p.prosecdef
     and 'search_path=""' = any(p.proconfig)),
  'MVP 5 RPCs are SECURITY DEFINER with empty search_path'
);

select ok(
  has_function_privilege('authenticated', 'public.register_device_token(text,text,text)', 'EXECUTE')
    and has_function_privilege('authenticated', 'public.unregister_device_token(text)', 'EXECUTE')
    and has_function_privilege('authenticated', 'public.mark_notification_read(uuid)', 'EXECUTE')
    and has_function_privilege('authenticated', 'public.set_notification_preferences(boolean,timestamptz)', 'EXECUTE')
    and not has_function_privilege('anon', 'public.register_device_token(text,text,text)', 'EXECUTE')
    and not has_function_privilege('anon', 'public.mark_notification_read(uuid)', 'EXECUTE')
    and not has_function_privilege('service_role', 'public.register_device_token(text,text,text)', 'EXECUTE'),
  'MVP 5 client RPCs are granted only to authenticated'
);

select ok(
  has_function_privilege('service_role', 'public.enqueue_due_reminders(timestamptz)', 'EXECUTE')
    and not has_function_privilege('authenticated', 'public.enqueue_due_reminders(timestamptz)', 'EXECUTE')
    and not has_function_privilege('anon', 'public.enqueue_due_reminders(timestamptz)', 'EXECUTE'),
  'due-reminder enqueue is callable only by service_role (cron)'
);

select ok(
  exists (
    select 1 from pg_catalog.pg_constraint
    where conrelid = 'public.notifications'::regclass and contype = 'u'
      and pg_catalog.pg_get_constraintdef(oid) like '%dedupe_key%'
  ),
  'notifications enforce one row per recipient dedupe key'
);

select ok(
  exists (select 1 from pg_catalog.pg_trigger where tgname = 'on_membership_insert_notify' and not tgisinternal)
    and exists (select 1 from pg_catalog.pg_trigger where tgname = 'on_contribution_status_notify' and not tgisinternal)
    and exists (select 1 from pg_catalog.pg_trigger where tgname = 'on_round_active_notify' and not tgisinternal)
    and exists (select 1 from pg_catalog.pg_trigger where tgname = 'on_notification_insert_dispatch' and not tgisinternal)
    and exists (select 1 from pg_catalog.pg_trigger where tgname = 'on_profile_created_create_notification_preferences' and not tgisinternal),
  'event, dispatch, and preference triggers are installed'
);

select ok(
  exists (select 1 from pg_catalog.pg_publication_tables where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'notifications'),
  'notifications are published for Realtime'
);

select ok(
  exists (select 1 from cron.job where jobname = 'gamiya-due-reminders' and schedule = '0 * * * *'),
  'hourly pg_cron due-reminder job is scheduled'
);

select * from finish();

rollback;

-- MVP 7 — hardening invariants: retry scheduling, data export, ping invoker.

begin;

select plan(8);

select ok(
  exists (select 1 from information_schema.columns
          where table_schema = 'public' and table_name = 'notifications'
            and column_name = 'next_attempt_at')
    and exists (select 1 from information_schema.columns
          where table_schema = 'public' and table_name = 'notifications'
            and column_name = 'last_attempt_at'),
  'notifications carry retry scheduling columns'
);

select ok(
  exists (select 1 from pg_catalog.pg_indexes
          where schemaname = 'public' and indexname = 'notifications_retry_idx'),
  'retry index exists'
);

select ok(
  has_function_privilege('service_role', 'public.redispatch_notifications(timestamptz)', 'EXECUTE')
    and not has_function_privilege('authenticated', 'public.redispatch_notifications(timestamptz)', 'EXECUTE')
    and not has_function_privilege('anon', 'public.redispatch_notifications(timestamptz)', 'EXECUTE'),
  'redispatch is service-role only'
);

select ok(
  exists (select 1 from cron.job
          where jobname = 'gamiya-due-reminders'
            and schedule = '0 * * * *'
            and command like '%redispatch_notifications%'),
  'hourly job also redispatches failed notifications'
);

select ok(
  has_function_privilege('authenticated', 'public.my_data_export()', 'EXECUTE')
    and not has_function_privilege('anon', 'public.my_data_export()', 'EXECUTE')
    and exists (
      select 1 from pg_catalog.pg_proc p
      join pg_catalog.pg_namespace n on n.oid = p.pronamespace
      where n.nspname = 'public' and p.proname = 'my_data_export'
        and not p.prosecdef
        and 'search_path=""' = any(p.proconfig)
    ),
  'my_data_export is invoker-only for authenticated'
);

select ok(
  not exists (
    select 1 from pg_catalog.pg_proc p
    join pg_catalog.pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'public' and p.proname = 'ping' and p.prosecdef
  ),
  'ping runs as security invoker (no definer rights needed)'
);

select ok(
  exists (select 1 from storage.buckets where id = 'app-releases' and public),
  'public app-releases bucket exists for the update manifest'
);

select ok(
  exists (select 1 from pg_catalog.pg_proc p
          join pg_catalog.pg_namespace n on n.oid = p.pronamespace
          where n.nspname = 'public' and p.proname = 'redispatch_notifications'
            and p.prosrc like '%n.status = ''failed''%'),
  'redispatch also selects stale failed rows with null next_attempt_at'
);

select * from finish();

rollback;

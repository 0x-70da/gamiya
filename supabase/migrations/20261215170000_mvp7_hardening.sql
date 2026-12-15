-- MVP 7 — notification retry scheduling, personal-data export, ping hardening,
-- public app-releases bucket for the update manifest.

alter table public.notifications
  add column last_attempt_at timestamptz,
  add column next_attempt_at timestamptz;

create index notifications_retry_idx
  on public.notifications (next_attempt_at)
  where status in ('pending', 'failed');

create or replace function public.redispatch_notifications(
  p_now timestamptz default pg_catalog.now()
)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_url text;
  v_key text;
  v_row record;
  v_count integer := 0;
begin
  select ds.decrypted_secret into v_url
  from vault.decrypted_secrets as ds
  where ds.name = 'supabase_url';
  if v_url is null or pg_catalog.btrim(v_url) = '' then
    v_url = pg_catalog.current_setting('app.supabase_url', true);
  end if;
  select ds.decrypted_secret into v_key
  from vault.decrypted_secrets as ds
  where ds.name = 'service_role_key';
  if v_key is null or pg_catalog.btrim(v_key) = '' then
    v_key = pg_catalog.current_setting('app.service_role_key', true);
  end if;
  if v_url is null or pg_catalog.btrim(v_url) = ''
     or v_key is null or pg_catalog.btrim(v_key) = '' then
    return 0;
  end if;

  for v_row in
    select n.id
    from public.notifications as n
    where n.status in ('pending', 'failed')
      and n.attempts < 5
      and (
        (n.next_attempt_at is not null and n.next_attempt_at <= p_now)
        or (n.next_attempt_at is null and n.status = 'pending'
            and n.created_at < p_now - interval '5 minutes')
      )
    order by n.created_at
    limit 100
  loop
    perform net.http_post(
      url := pg_catalog.rtrim(v_url, '/') || '/functions/v1/send-push',
      headers := pg_catalog.jsonb_build_object(
        'Authorization', 'Bearer ' || v_key,
        'Content-Type', 'application/json'
      ),
      body := pg_catalog.jsonb_build_object('notification_id', v_row.id)
    );
    v_count := v_count + 1;
  end loop;
  return v_count;
end;
$$;

revoke all on function public.redispatch_notifications(timestamptz) from public, anon, authenticated;
grant execute on function public.redispatch_notifications(timestamptz) to service_role;

do $$
begin
  perform cron.schedule(
    'gamiya-due-reminders',
    '0 * * * *',
    $job$select public.enqueue_due_reminders(); select public.redispatch_notifications()$job$
  );
exception when others then
  raise notice 'pg_cron rescheduling skipped: %', sqlerrm;
end;
$$;

create or replace function public.my_data_export()
returns jsonb
language plpgsql
stable
security invoker
set search_path = ''
as $$
declare
  v_actor_id uuid;
begin
  v_actor_id = (select auth.uid());
  if v_actor_id is null then
    raise exception using message = 'NOT_AUTHENTICATED';
  end if;
  return pg_catalog.jsonb_build_object(
    'exported_at', pg_catalog.now(),
    'profile', (
      select pg_catalog.to_jsonb(p.*) from public.profiles as p where p.id = v_actor_id
    ),
    'memberships', (
      select pg_catalog.coalesce(pg_catalog.jsonb_agg(pg_catalog.to_jsonb(m.*)), '[]'::jsonb)
      from public.memberships as m where m.user_id = v_actor_id
    ),
    'contributions', (
      select pg_catalog.coalesce(pg_catalog.jsonb_agg(pg_catalog.to_jsonb(c.*)), '[]'::jsonb)
      from public.contributions as c where c.user_id = v_actor_id
    ),
    'notifications', (
      select pg_catalog.coalesce(pg_catalog.jsonb_agg(pg_catalog.to_jsonb(n.*)), '[]'::jsonb)
      from public.notifications as n where n.user_id = v_actor_id
    ),
    'device_token_count', (
      select pg_catalog.count(*) from public.device_tokens as t where t.user_id = v_actor_id
    ),
    'preferences', (
      select pg_catalog.to_jsonb(pref.*) from public.notification_preferences as pref
      where pref.user_id = v_actor_id
    )
  );
end;
$$;

revoke all on function public.my_data_export() from public, anon, service_role;
grant execute on function public.my_data_export() to authenticated;

-- ping needs no definer rights (constant response); invoker removes the
-- anon/authenticated security-definer advisor findings for it.
alter function public.ping() security invoker;

insert into storage.buckets (id, name, public)
values ('app-releases', 'app-releases', true)
on conflict (id) do nothing;

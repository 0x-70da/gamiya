-- MVP 7 review fix: rows marked 'failed' before the retry columns existed
-- have next_attempt_at = null and were never selected for redispatch
-- (the original clause only covered null-next pending rows). Select stale
-- failed rows too, so the pre-MVP-7 backlog drains through send-push.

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
        or (n.next_attempt_at is null and n.status = 'failed'
            and coalesce(n.last_attempt_at, n.created_at)
              < p_now - interval '5 minutes')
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

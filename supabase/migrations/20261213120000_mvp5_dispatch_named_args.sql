-- MVP 5 dispatch fix: pg_net http_post positional order is
-- (url, body, params, headers, timeout). Use named notation so the
-- headers/body are unambiguous.

create or replace function private.dispatch_notification()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_url text;
  v_key text;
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
    return new;
  end if;
  perform net.http_post(
    url := pg_catalog.rtrim(v_url, '/') || '/functions/v1/send-push',
    headers := pg_catalog.jsonb_build_object(
      'Authorization', 'Bearer ' || v_key,
      'Content-Type', 'application/json'
    ),
    body := pg_catalog.jsonb_build_object('notification_id', new.id)
  );
  return new;
end;
$$;

revoke all on function private.dispatch_notification() from public, anon, authenticated, service_role;

-- MVP 5 fix: enqueue_notification compared a boolean diagnostic target
-- against an integer row_count, which aborted transactions that created
-- notifications (member joins, payments, round activations).

create or replace function private.enqueue_notification(
  p_user_id uuid,
  p_type text,
  p_gamiya_id uuid,
  p_dedupe_key text,
  p_data jsonb,
  p_now timestamptz default pg_catalog.now()
)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_prefs public.notification_preferences%rowtype;
  v_inserted integer;
begin
  if p_user_id is null then
    return false;
  end if;
  select * into v_prefs
  from public.notification_preferences as pref
  where pref.user_id = p_user_id;
  if found then
    if v_prefs.muted_until is not null and v_prefs.muted_until > p_now then
      return false;
    end if;
    if not v_prefs.reminders_enabled
       and p_type in ('due_reminder', 'overdue_organizer') then
      return false;
    end if;
  end if;
  insert into public.notifications (user_id, gamiya_id, type, dedupe_key, data)
  values (p_user_id, p_gamiya_id, p_type, p_dedupe_key, coalesce(p_data, '{}'::jsonb))
  on conflict (user_id, dedupe_key) do nothing;
  get diagnostics v_inserted = row_count;
  return v_inserted > 0;
end;
$$;

revoke all on function private.enqueue_notification(uuid, text, uuid, text, jsonb, timestamptz)
  from public, anon, authenticated, service_role;

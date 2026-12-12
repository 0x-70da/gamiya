-- MVP 5 — notifications, device tokens, preferences, reminders, and dispatch.

create table public.device_tokens (
  id uuid primary key default pg_catalog.gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  token text not null unique check (pg_catalog.length(pg_catalog.btrim(token)) between 1 and 4096),
  platform text not null check (platform in ('android', 'ios', 'web')),
  locale text check (locale is null or locale in ('ar', 'en')),
  created_at timestamptz not null default pg_catalog.now(),
  last_seen_at timestamptz not null default pg_catalog.now()
);

create table public.notifications (
  id uuid primary key default pg_catalog.gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  gamiya_id uuid references public.gamiyas (id) on delete cascade,
  type text not null check (
    type in (
      'member_joined', 'payment_claimed', 'payment_confirmed',
      'payment_rejected', 'round_started', 'recipient_you',
      'due_reminder', 'overdue_organizer'
    )
  ),
  dedupe_key text not null check (pg_catalog.length(pg_catalog.btrim(dedupe_key)) between 1 and 300),
  data jsonb not null default '{}'::jsonb check (pg_catalog.jsonb_typeof(data) = 'object'),
  status text not null default 'pending'
    check (status in ('pending', 'sent', 'failed', 'skipped')),
  attempts integer not null default 0 check (attempts >= 0),
  last_error text,
  read_at timestamptz,
  sent_at timestamptz,
  created_at timestamptz not null default pg_catalog.now(),
  unique (user_id, dedupe_key)
);

create index notifications_user_created_idx
  on public.notifications (user_id, created_at desc);
create index notifications_pending_idx
  on public.notifications (created_at)
  where status = 'pending';
create index notifications_gamiya_idx
  on public.notifications (gamiya_id);
create index device_tokens_user_idx
  on public.device_tokens (user_id);

create table public.notification_preferences (
  user_id uuid primary key references public.profiles (id) on delete cascade,
  reminders_enabled boolean not null default true,
  muted_until timestamptz,
  created_at timestamptz not null default pg_catalog.now()
);

alter table public.device_tokens enable row level security;
alter table public.notifications enable row level security;
alter table public.notification_preferences enable row level security;

create policy device_tokens_select_own
  on public.device_tokens for select
  to authenticated
  using (user_id = (select auth.uid()));

create policy notifications_select_own
  on public.notifications for select
  to authenticated
  using (user_id = (select auth.uid()));

create policy notification_preferences_select_own
  on public.notification_preferences for select
  to authenticated
  using (user_id = (select auth.uid()));

revoke all on public.device_tokens from public, anon;
grant select on public.device_tokens to authenticated;

revoke all on public.notifications from public, anon;
grant select on public.notifications to authenticated;
grant select, update on public.notifications to service_role;

revoke all on public.notification_preferences from public, anon;
grant select on public.notification_preferences to authenticated;

-- Preferences rows for existing profiles; trigger covers new sign-ups.
insert into public.notification_preferences (user_id)
select p.id from public.profiles as p
on conflict (user_id) do nothing;

create function private.create_notification_preferences()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.notification_preferences (user_id)
  values (new.id)
  on conflict (user_id) do nothing;
  return new;
end;
$$;

revoke all on function private.create_notification_preferences() from public, anon, authenticated, service_role;

create trigger on_profile_created_create_notification_preferences
  after insert on public.profiles
  for each row execute function private.create_notification_preferences();

-- Central enqueue helper: preference-aware, idempotent via dedupe key.
create function private.enqueue_notification(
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
  v_found boolean;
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
  get diagnostics v_found = row_count;
  return v_found > 0;
end;
$$;

revoke all on function private.enqueue_notification(uuid, text, uuid, text, jsonb, timestamptz)
  from public, anon, authenticated, service_role;

create function private.notify_member_joined()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_organizer_id uuid;
begin
  if new.role <> 'member' then
    return new;
  end if;
  select g.organizer_id into v_organizer_id
  from public.gamiyas as g where g.id = new.gamiya_id;
  if v_organizer_id is null or v_organizer_id = new.user_id then
    return new;
  end if;
  perform private.enqueue_notification(
    v_organizer_id,
    'member_joined',
    new.gamiya_id,
    'member_joined:' || new.gamiya_id::text || ':' || new.user_id::text,
    pg_catalog.jsonb_build_object('member_id', new.user_id)
  );
  return new;
end;
$$;

revoke all on function private.notify_member_joined() from public, anon, authenticated, service_role;

create trigger on_membership_insert_notify
  after insert on public.memberships
  for each row execute function private.notify_member_joined();

create function private.notify_contribution_transition()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_organizer_id uuid;
  v_recipient_id uuid;
  v_target_id uuid;
begin
  select g.organizer_id into v_organizer_id
  from public.gamiyas as g where g.id = new.gamiya_id;
  select r.recipient_id into v_recipient_id
  from public.rounds as r where r.id = new.round_id;

  if new.status = 'claimed' and old.status <> 'claimed' then
    foreach v_target_id in array array[v_organizer_id, v_recipient_id] loop
      if v_target_id is not null and v_target_id <> new.user_id then
        perform private.enqueue_notification(
          v_target_id,
          'payment_claimed',
          new.gamiya_id,
          'payment_claimed:' || new.id::text || ':' || coalesce(new.claimed_at::text, ''),
          pg_catalog.jsonb_build_object(
            'round_id', new.round_id,
            'contribution_id', new.id
          )
        );
      end if;
    end loop;
  elsif new.status = 'confirmed' and old.status <> 'confirmed' then
    perform private.enqueue_notification(
      new.user_id,
      'payment_confirmed',
      new.gamiya_id,
      'payment_confirmed:' || new.id::text,
      pg_catalog.jsonb_build_object(
        'round_id', new.round_id,
        'contribution_id', new.id,
        'confirmed_by', new.confirmed_by
      )
    );
  elsif new.status = 'pending' and old.status = 'claimed'
        and new.rejected_at is not null then
    perform private.enqueue_notification(
      new.user_id,
      'payment_rejected',
      new.gamiya_id,
      'payment_rejected:' || new.id::text || ':' || new.rejected_at::text,
      pg_catalog.jsonb_build_object(
        'round_id', new.round_id,
        'contribution_id', new.id,
        'reason', new.reject_reason
      )
    );
  end if;
  return new;
end;
$$;

revoke all on function private.notify_contribution_transition() from public, anon, authenticated, service_role;

create trigger on_contribution_status_notify
  after update of status on public.contributions
  for each row execute function private.notify_contribution_transition();

create function private.notify_round_activated()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_member_id uuid;
begin
  if new.status <> 'active' then
    return new;
  end if;
  if tg_op = 'UPDATE' and old.status = 'active' then
    return new;
  end if;
  for v_member_id in
    select m.user_id from public.memberships as m where m.gamiya_id = new.gamiya_id
  loop
    perform private.enqueue_notification(
      v_member_id,
      'round_started',
      new.gamiya_id,
      'round_started:' || new.id::text,
      pg_catalog.jsonb_build_object('round_id', new.id)
    );
  end loop;
  perform private.enqueue_notification(
    new.recipient_id,
    'recipient_you',
    new.gamiya_id,
    'recipient_you:' || new.id::text,
    pg_catalog.jsonb_build_object('round_id', new.id)
  );
  return new;
end;
$$;

revoke all on function private.notify_round_activated() from public, anon, authenticated, service_role;

create trigger on_round_active_notify
  after insert or update of status on public.rounds
  for each row execute function private.notify_round_activated();

create function public.register_device_token(
  p_token text,
  p_platform text,
  p_locale text
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_actor_id uuid := (select auth.uid());
  v_token text := pg_catalog.btrim(coalesce(p_token, ''));
begin
  if v_actor_id is null then
    raise exception using message = 'NOT_AUTHENTICATED';
  end if;
  if pg_catalog.length(v_token) not between 1 and 4096 then
    raise exception using message = 'INVALID_DEVICE_TOKEN';
  end if;
  if p_platform is null or p_platform not in ('android', 'ios', 'web') then
    raise exception using message = 'INVALID_PLATFORM';
  end if;
  if p_locale is not null and pg_catalog.btrim(p_locale) not in ('ar', 'en') then
    raise exception using message = 'INVALID_LOCALE';
  end if;
  insert into public.device_tokens (user_id, token, platform, locale, last_seen_at)
  values (
    v_actor_id,
    v_token,
    p_platform,
    case when p_locale is null then null else pg_catalog.btrim(p_locale) end,
    pg_catalog.now()
  )
  on conflict (token) do update set
    user_id = excluded.user_id,
    platform = excluded.platform,
    locale = coalesce(excluded.locale, public.device_tokens.locale),
    last_seen_at = pg_catalog.now();
end;
$$;

create function public.unregister_device_token(p_token text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_actor_id uuid := (select auth.uid());
begin
  if v_actor_id is null then
    raise exception using message = 'NOT_AUTHENTICATED';
  end if;
  delete from public.device_tokens as t
  where t.token = pg_catalog.btrim(coalesce(p_token, ''))
    and t.user_id = v_actor_id;
end;
$$;

create function public.mark_notification_read(p_notification_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_actor_id uuid := (select auth.uid());
  v_updated integer;
begin
  if v_actor_id is null then
    raise exception using message = 'NOT_AUTHENTICATED';
  end if;
  update public.notifications as n
    set read_at = coalesce(n.read_at, pg_catalog.now())
  where n.id = p_notification_id and n.user_id = v_actor_id;
  get diagnostics v_updated = row_count;
  if v_updated = 0 then
    raise exception using message = 'NOTIFICATION_NOT_FOUND';
  end if;
end;
$$;

create function public.set_notification_preferences(
  p_reminders_enabled boolean,
  p_muted_until timestamptz
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_actor_id uuid := (select auth.uid());
begin
  if v_actor_id is null then
    raise exception using message = 'NOT_AUTHENTICATED';
  end if;
  if p_reminders_enabled is null then
    raise exception using message = 'INVALID_PREFERENCES';
  end if;
  if p_muted_until is not null and p_muted_until <= pg_catalog.now() then
    raise exception using message = 'INVALID_MUTE_UNTIL';
  end if;
  insert into public.notification_preferences (user_id, reminders_enabled, muted_until)
  values (v_actor_id, p_reminders_enabled, p_muted_until)
  on conflict (user_id) do update set
    reminders_enabled = excluded.reminders_enabled,
    muted_until = excluded.muted_until;
end;
$$;

create function public.enqueue_due_reminders(p_now timestamptz default pg_catalog.now())
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_now timestamptz := coalesce(p_now, pg_catalog.now());
  v_cairo_ts timestamp := v_now at time zone 'Africa/Cairo';
  v_today date := v_cairo_ts::date;
  v_time time := v_cairo_ts::time;
  v_count integer := 0;
  v_row record;
  v_stage text;
begin
  for v_row in
    select c.id as contribution_id, c.user_id as payer_id, c.gamiya_id,
           g.organizer_id, r.id as round_id, r.due_date
    from public.contributions as c
    join public.rounds as r on r.id = c.round_id
    join public.gamiyas as g on g.id = c.gamiya_id
    where r.status = 'active' and g.status = 'active' and c.status <> 'confirmed'
  loop
    v_stage := null;
    if v_row.due_date = v_today + 2 then
      v_stage := 'd2';
    elsif v_row.due_date = v_today + 1 then
      v_stage := 'd1';
    elsif v_row.due_date = v_today and v_time >= time '09:00' then
      v_stage := 'd0';
    end if;

    if v_stage is not null then
      if private.enqueue_notification(
        v_row.payer_id,
        'due_reminder',
        v_row.gamiya_id,
        'due:' || v_row.contribution_id::text || ':' || v_stage || ':' || v_row.due_date::text,
        pg_catalog.jsonb_build_object(
          'round_id', v_row.round_id,
          'contribution_id', v_row.contribution_id,
          'stage', v_stage
        ),
        v_now
      ) then
        v_count := v_count + 1;
      end if;
    end if;

    if v_row.due_date < v_today and v_time >= time '09:00' then
      if private.enqueue_notification(
        v_row.organizer_id,
        'overdue_organizer',
        v_row.gamiya_id,
        'overdue:' || v_row.contribution_id::text || ':' || v_today::text,
        pg_catalog.jsonb_build_object(
          'round_id', v_row.round_id,
          'contribution_id', v_row.contribution_id
        ),
        v_now
      ) then
        v_count := v_count + 1;
      end if;
    end if;
  end loop;
  return v_count;
end;
$$;

revoke all on function public.register_device_token(text, text, text) from public, anon, service_role;
revoke all on function public.unregister_device_token(text) from public, anon, service_role;
revoke all on function public.mark_notification_read(uuid) from public, anon, service_role;
revoke all on function public.set_notification_preferences(boolean, timestamptz) from public, anon, service_role;
revoke all on function public.enqueue_due_reminders(timestamptz) from public, anon, authenticated;
grant execute on function public.register_device_token(text, text, text) to authenticated;
grant execute on function public.unregister_device_token(text) to authenticated;
grant execute on function public.mark_notification_read(uuid) to authenticated;
grant execute on function public.set_notification_preferences(boolean, timestamptz) to authenticated;
grant execute on function public.enqueue_due_reminders(timestamptz) to service_role;

-- Optional pg_net dispatch to the send-push Edge Function. Inert unless the
-- app.supabase_url / app.service_role_key database settings are configured;
-- otherwise configure a Dashboard Database Webhook instead (exactly one).
create function private.dispatch_notification()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_url text := pg_catalog.current_setting('app.supabase_url', true);
  v_key text := pg_catalog.current_setting('app.service_role_key', true);
begin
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

create trigger on_notification_insert_dispatch
  after insert on public.notifications
  for each row execute function private.dispatch_notification();

do $$
begin
  perform cron.schedule(
    'gamiya-due-reminders',
    '0 * * * *',
    $job$select public.enqueue_due_reminders()$job$
  );
exception when others then
  raise notice 'pg_cron scheduling skipped: %', sqlerrm;
end;
$$;

do $$
begin
  if not exists (
    select 1 from pg_catalog.pg_publication_tables
    where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'notifications'
  ) then
    alter publication supabase_realtime add table public.notifications;
  end if;
end;
$$;

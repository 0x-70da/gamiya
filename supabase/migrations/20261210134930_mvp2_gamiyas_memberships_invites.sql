-- MVP 2 — draft gamiyas, memberships, invitations, and append-only activity.

create schema if not exists private;
revoke all on schema private from public, anon, authenticated;
grant usage on schema private to authenticated;

create table public.gamiyas (
  id uuid primary key default pg_catalog.gen_random_uuid(),
  name text not null
    check (
      name = pg_catalog.btrim(name, E' \t\n\r\f\v')
      and pg_catalog.char_length(name) between 1 and 80
    ),
  organizer_id uuid not null references public.profiles (id) on delete restrict,
  contribution_amount bigint not null check (contribution_amount > 0),
  currency text not null default 'EGP' check (currency = 'EGP'),
  frequency text not null check (frequency in ('weekly', 'biweekly', 'monthly')),
  start_date date not null,
  payout_order_mode text not null check (payout_order_mode in ('manual', 'random')),
  max_members integer not null check (max_members between 3 and 30),
  status text not null default 'draft'
    check (status in ('draft', 'active', 'completed', 'cancelled')),
  created_at timestamptz not null default pg_catalog.now()
);

create index gamiyas_organizer_id_idx on public.gamiyas (organizer_id);

create table public.memberships (
  gamiya_id uuid not null references public.gamiyas (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  role text not null check (role in ('organizer', 'member')),
  joined_at timestamptz not null default pg_catalog.now(),
  payout_position integer check (payout_position is null or payout_position > 0),
  primary key (gamiya_id, user_id)
);

create index memberships_user_id_idx on public.memberships (user_id);
create unique index memberships_one_organizer_per_gamiya_idx
  on public.memberships (gamiya_id)
  where role = 'organizer';

create table public.invites (
  id uuid primary key default pg_catalog.gen_random_uuid(),
  gamiya_id uuid not null references public.gamiyas (id) on delete cascade,
  code text not null unique
    check (code ~ '^[A-HJ-NP-Z2-9]{8}$'),
  created_by uuid references public.profiles (id) on delete set null,
  created_at timestamptz not null default pg_catalog.now(),
  expires_at timestamptz,
  revoked_at timestamptz,
  check (expires_at is null or expires_at > created_at)
);

create index invites_gamiya_id_idx on public.invites (gamiya_id);
create index invites_created_by_idx on public.invites (created_by);

create table public.activity_events (
  id uuid primary key default pg_catalog.gen_random_uuid(),
  gamiya_id uuid not null references public.gamiyas (id) on delete cascade,
  actor_id uuid references public.profiles (id) on delete set null,
  event_type text not null check (
    event_type in (
      'gamiya_created',
      'gamiya_draft_updated',
      'invite_created',
      'invite_revoked',
      'member_joined',
      'member_left',
      'member_removed',
      'gamiya_cancelled'
    )
  ),
  payload jsonb not null default '{}'::jsonb check (pg_catalog.jsonb_typeof(payload) = 'object'),
  created_at timestamptz not null default pg_catalog.now()
);

create index activity_events_gamiya_created_idx
  on public.activity_events (gamiya_id, created_at desc);
create index activity_events_actor_id_idx on public.activity_events (actor_id);

alter table public.gamiyas enable row level security;
alter table public.memberships enable row level security;
alter table public.invites enable row level security;
alter table public.activity_events enable row level security;

create function private.is_gamiya_member(p_gamiya_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.memberships as m
    where m.gamiya_id = p_gamiya_id
      and m.user_id = (select auth.uid())
  );
$$;

create function private.shares_gamiya_with(p_other_user_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.memberships as mine
    join public.memberships as theirs on theirs.gamiya_id = mine.gamiya_id
    where mine.user_id = (select auth.uid())
      and theirs.user_id = p_other_user_id
  );
$$;

revoke all on function private.is_gamiya_member(uuid) from public, anon, authenticated, service_role;
revoke all on function private.shares_gamiya_with(uuid) from public, anon, authenticated, service_role;
grant execute on function private.is_gamiya_member(uuid) to authenticated;
grant execute on function private.shares_gamiya_with(uuid) to authenticated;

create policy "Gamiya members can read co-member profiles"
  on public.profiles
  for select
  to authenticated
  using ((select private.shares_gamiya_with(id)));

create policy "Gamiya members can read their gamiyas"
  on public.gamiyas
  for select
  to authenticated
  using ((select private.is_gamiya_member(id)));

create policy "Gamiya members can read memberships"
  on public.memberships
  for select
  to authenticated
  using ((select private.is_gamiya_member(gamiya_id)));

create policy "Organizers can read their invites"
  on public.invites
  for select
  to authenticated
  using (
    exists (
      select 1
      from public.gamiyas as g
      where g.id = invites.gamiya_id
        and g.organizer_id = (select auth.uid())
    )
  );

create policy "Gamiya members can read activity"
  on public.activity_events
  for select
  to authenticated
  using ((select private.is_gamiya_member(gamiya_id)));

revoke all on table public.gamiyas, public.memberships, public.invites, public.activity_events
  from anon, authenticated, service_role;
grant select on table public.gamiyas, public.memberships, public.invites, public.activity_events
  to authenticated;

create function public.create_gamiya(
  p_name text,
  p_contribution_amount bigint,
  p_frequency text,
  p_start_date date,
  p_payout_order_mode text,
  p_max_members integer
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_actor_id uuid := (select auth.uid());
  v_gamiya_id uuid;
  v_name text;
begin
  if v_actor_id is null then
    raise exception using message = 'NOT_AUTHENTICATED';
  end if;

  v_name := pg_catalog.btrim(coalesce(p_name, ''), E' \t\n\r\f\v');
  if pg_catalog.char_length(v_name) not between 1 and 80 then
    raise exception using message = 'INVALID_GAMIYA_NAME';
  end if;
  if p_contribution_amount is null or p_contribution_amount <= 0 then
    raise exception using message = 'INVALID_CONTRIBUTION_AMOUNT';
  end if;
  if p_frequency is null or p_frequency not in ('weekly', 'biweekly', 'monthly') then
    raise exception using message = 'INVALID_FREQUENCY';
  end if;
  if p_start_date is null then
    raise exception using message = 'INVALID_START_DATE';
  end if;
  if p_payout_order_mode is null or p_payout_order_mode not in ('manual', 'random') then
    raise exception using message = 'INVALID_PAYOUT_ORDER_MODE';
  end if;
  if p_max_members is null or p_max_members not between 3 and 30 then
    raise exception using message = 'INVALID_MAX_MEMBERS';
  end if;

  insert into public.gamiyas (
    name, organizer_id, contribution_amount, frequency, start_date,
    payout_order_mode, max_members
  )
  values (
    v_name, v_actor_id, p_contribution_amount, p_frequency, p_start_date,
    p_payout_order_mode, p_max_members
  )
  returning id into v_gamiya_id;

  insert into public.memberships (gamiya_id, user_id, role)
  values (v_gamiya_id, v_actor_id, 'organizer');

  insert into public.activity_events (gamiya_id, actor_id, event_type, payload)
  values (
    v_gamiya_id,
    v_actor_id,
    'gamiya_created',
    pg_catalog.jsonb_build_object('name', v_name)
  );

  return v_gamiya_id;
end;
$$;

create function public.update_gamiya_draft(
  p_gamiya_id uuid,
  p_name text,
  p_contribution_amount bigint,
  p_frequency text,
  p_start_date date,
  p_payout_order_mode text,
  p_max_members integer
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_actor_id uuid := (select auth.uid());
  v_organizer_id uuid;
  v_status text;
  v_name text;
  v_member_count integer;
begin
  if v_actor_id is null then
    raise exception using message = 'NOT_AUTHENTICATED';
  end if;

  select g.organizer_id, g.status
    into v_organizer_id, v_status
    from public.gamiyas as g
    where g.id = p_gamiya_id
    for update;
  if not found then
    raise exception using message = 'GAMIYA_NOT_FOUND';
  end if;
  if v_organizer_id <> v_actor_id then
    raise exception using message = 'NOT_ORGANIZER';
  end if;
  if v_status <> 'draft' then
    raise exception using message = 'GAMIYA_NOT_DRAFT';
  end if;

  v_name := pg_catalog.btrim(coalesce(p_name, ''), E' \t\n\r\f\v');
  if pg_catalog.char_length(v_name) not between 1 and 80 then
    raise exception using message = 'INVALID_GAMIYA_NAME';
  end if;
  if p_contribution_amount is null or p_contribution_amount <= 0 then
    raise exception using message = 'INVALID_CONTRIBUTION_AMOUNT';
  end if;
  if p_frequency is null or p_frequency not in ('weekly', 'biweekly', 'monthly') then
    raise exception using message = 'INVALID_FREQUENCY';
  end if;
  if p_start_date is null then
    raise exception using message = 'INVALID_START_DATE';
  end if;
  if p_payout_order_mode is null or p_payout_order_mode not in ('manual', 'random') then
    raise exception using message = 'INVALID_PAYOUT_ORDER_MODE';
  end if;
  if p_max_members is null or p_max_members not between 3 and 30 then
    raise exception using message = 'INVALID_MAX_MEMBERS';
  end if;
  select pg_catalog.count(*)::integer
    into v_member_count
    from public.memberships as m
    where m.gamiya_id = p_gamiya_id;
  if p_max_members < v_member_count then
    raise exception using message = 'GAMIYA_FULL';
  end if;

  update public.gamiyas
    set name = v_name,
        contribution_amount = p_contribution_amount,
        frequency = p_frequency,
        start_date = p_start_date,
        payout_order_mode = p_payout_order_mode,
        max_members = p_max_members
    where id = p_gamiya_id;

  insert into public.activity_events (gamiya_id, actor_id, event_type, payload)
  values (
    p_gamiya_id,
    v_actor_id,
    'gamiya_draft_updated',
    pg_catalog.jsonb_build_object('name', v_name)
  );
end;
$$;

create function private.create_invite_impl(
  p_gamiya_id uuid,
  p_expires_at timestamptz,
  p_now timestamptz default pg_catalog.now()
)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_actor_id uuid := (select auth.uid());
  v_organizer_id uuid;
  v_status text;
  v_max_members integer;
  v_member_count integer;
  v_index integer;
  v_alphabet constant text := 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  v_random_bytes bytea;
  v_code text;
  v_attempt integer;
  v_invite_id uuid;
  v_now timestamptz := coalesce(p_now, pg_catalog.now());
begin
  if v_actor_id is null then
    raise exception using message = 'NOT_AUTHENTICATED';
  end if;
  select g.organizer_id, g.status, g.max_members
    into v_organizer_id, v_status, v_max_members
    from public.gamiyas as g
    where g.id = p_gamiya_id
    for update;
  if not found then
    raise exception using message = 'GAMIYA_NOT_FOUND';
  end if;
  if v_organizer_id <> v_actor_id then
    raise exception using message = 'NOT_ORGANIZER';
  end if;
  if v_status <> 'draft' then
    raise exception using message = 'GAMIYA_NOT_DRAFT';
  end if;
  if p_expires_at is not null and p_expires_at <= v_now then
    raise exception using message = 'INVALID_INVITE_EXPIRY';
  end if;

  select pg_catalog.count(*)::integer
    into v_member_count
    from public.memberships as m
    where m.gamiya_id = p_gamiya_id;
  if v_member_count >= v_max_members then
    raise exception using message = 'GAMIYA_FULL';
  end if;

  for v_attempt in 1..5 loop
    v_random_bytes := extensions.gen_random_bytes(8);
    v_code := '';
    for v_index in 0..7 loop
      v_code := v_code || pg_catalog.substr(
        v_alphabet,
        pg_catalog.get_byte(v_random_bytes, v_index) % 32 + 1,
        1
      );
    end loop;

    begin
      insert into public.invites (gamiya_id, code, created_by, created_at, expires_at)
      values (p_gamiya_id, v_code, v_actor_id, v_now, p_expires_at)
      returning id into v_invite_id;
      exit;
    exception when unique_violation then
      if v_attempt = 5 then
        raise exception using message = 'INVITE_CODE_GENERATION_FAILED';
      end if;
    end;
  end loop;

  insert into public.activity_events (gamiya_id, actor_id, event_type, payload)
  values (
    p_gamiya_id,
    v_actor_id,
    'invite_created',
    pg_catalog.jsonb_build_object('invite_id', v_invite_id, 'expires_at', p_expires_at)
  );

  return v_code;
end;
$$;

create function public.create_invite(
  p_gamiya_id uuid,
  p_expires_at timestamptz default null
)
returns text
language sql
security definer
set search_path = ''
as $$
  select private.create_invite_impl(p_gamiya_id, p_expires_at, pg_catalog.now());
$$;

create function private.revoke_invite_impl(
  p_invite_id uuid,
  p_now timestamptz default pg_catalog.now()
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_actor_id uuid := (select auth.uid());
  v_gamiya_id uuid;
  v_organizer_id uuid;
  v_status text;
  v_now timestamptz := coalesce(p_now, pg_catalog.now());
begin
  if v_actor_id is null then
    raise exception using message = 'NOT_AUTHENTICATED';
  end if;
  select i.gamiya_id into v_gamiya_id
    from public.invites as i
    where i.id = p_invite_id;
  if not found then
    raise exception using message = 'INVITE_NOT_FOUND';
  end if;
  select g.organizer_id, g.status
    into v_organizer_id, v_status
    from public.gamiyas as g
    where g.id = v_gamiya_id
    for update;
  if not found then
    raise exception using message = 'GAMIYA_NOT_FOUND';
  end if;
  if v_organizer_id <> v_actor_id then
    raise exception using message = 'NOT_ORGANIZER';
  end if;
  if v_status <> 'draft' then
    raise exception using message = 'GAMIYA_NOT_DRAFT';
  end if;

  update public.invites
    set revoked_at = v_now
    where id = p_invite_id
      and revoked_at is null;
  if found then
    insert into public.activity_events (gamiya_id, actor_id, event_type, payload)
    values (
      v_gamiya_id,
      v_actor_id,
      'invite_revoked',
      pg_catalog.jsonb_build_object('invite_id', p_invite_id)
    );
  end if;
end;
$$;

create function public.revoke_invite(p_invite_id uuid)
returns void
language sql
security definer
set search_path = ''
as $$
  select private.revoke_invite_impl(p_invite_id, pg_catalog.now());
$$;

create function private.join_gamiya_impl(
  p_code text,
  p_now timestamptz default pg_catalog.now()
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_actor_id uuid := (select auth.uid());
  v_code text := pg_catalog.upper(pg_catalog.btrim(coalesce(p_code, '')));
  v_gamiya_id uuid;
  v_organizer_id uuid;
  v_status text;
  v_max_members integer;
  v_member_count integer;
  v_now timestamptz := coalesce(p_now, pg_catalog.now());
begin
  if v_actor_id is null then
    raise exception using message = 'NOT_AUTHENTICATED';
  end if;
  if v_code !~ '^[A-HJ-NP-Z2-9]{8}$' then
    raise exception using message = 'INVALID_INVITE';
  end if;

  select i.gamiya_id into v_gamiya_id
    from public.invites as i
    where i.code = v_code;
  if not found then
    raise exception using message = 'INVALID_INVITE';
  end if;

  select g.organizer_id, g.status, g.max_members
    into v_organizer_id, v_status, v_max_members
    from public.gamiyas as g
    where g.id = v_gamiya_id
    for update;
  if not found or v_status <> 'draft' then
    raise exception using message = 'INVALID_INVITE';
  end if;

  if not exists (
    select 1
    from public.invites as i
    where i.gamiya_id = v_gamiya_id
      and i.code = v_code
      and i.revoked_at is null
      and (i.expires_at is null or i.expires_at > v_now)
  ) then
    raise exception using message = 'INVALID_INVITE';
  end if;
  if exists (
    select 1
    from public.memberships as m
    where m.gamiya_id = v_gamiya_id
      and m.user_id = v_actor_id
  ) then
    raise exception using message = 'ALREADY_MEMBER';
  end if;

  select pg_catalog.count(*)::integer
    into v_member_count
    from public.memberships as m
    where m.gamiya_id = v_gamiya_id;
  if v_member_count >= v_max_members then
    raise exception using message = 'GAMIYA_FULL';
  end if;

  insert into public.memberships (gamiya_id, user_id, role)
  values (v_gamiya_id, v_actor_id, 'member');
  insert into public.activity_events (gamiya_id, actor_id, event_type, payload)
  values (
    v_gamiya_id,
    v_actor_id,
    'member_joined',
    pg_catalog.jsonb_build_object('user_id', v_actor_id)
  );
  return v_gamiya_id;
end;
$$;

create function public.join_gamiya(p_code text)
returns uuid
language sql
security definer
set search_path = ''
as $$
  select private.join_gamiya_impl(p_code, pg_catalog.now());
$$;

create function public.leave_gamiya(p_gamiya_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_actor_id uuid := (select auth.uid());
  v_organizer_id uuid;
  v_status text;
begin
  if v_actor_id is null then
    raise exception using message = 'NOT_AUTHENTICATED';
  end if;
  select g.organizer_id, g.status
    into v_organizer_id, v_status
    from public.gamiyas as g
    where g.id = p_gamiya_id
    for update;
  if not found then
    raise exception using message = 'GAMIYA_NOT_FOUND';
  end if;
  if v_status <> 'draft' then
    raise exception using message = 'GAMIYA_NOT_DRAFT';
  end if;
  if v_organizer_id = v_actor_id then
    raise exception using message = 'ORGANIZER_CANNOT_LEAVE';
  end if;

  delete from public.memberships
    where gamiya_id = p_gamiya_id
      and user_id = v_actor_id;
  if not found then
    raise exception using message = 'MEMBER_NOT_FOUND';
  end if;
  insert into public.activity_events (gamiya_id, actor_id, event_type, payload)
  values (
    p_gamiya_id,
    v_actor_id,
    'member_left',
    pg_catalog.jsonb_build_object('user_id', v_actor_id)
  );
end;
$$;

create function public.remove_member(p_gamiya_id uuid, p_user_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_actor_id uuid := (select auth.uid());
  v_organizer_id uuid;
  v_status text;
  v_role text;
begin
  if v_actor_id is null then
    raise exception using message = 'NOT_AUTHENTICATED';
  end if;
  select g.organizer_id, g.status
    into v_organizer_id, v_status
    from public.gamiyas as g
    where g.id = p_gamiya_id
    for update;
  if not found then
    raise exception using message = 'GAMIYA_NOT_FOUND';
  end if;
  if v_organizer_id <> v_actor_id then
    raise exception using message = 'NOT_ORGANIZER';
  end if;
  if v_status <> 'draft' then
    raise exception using message = 'GAMIYA_NOT_DRAFT';
  end if;

  select m.role into v_role
    from public.memberships as m
    where m.gamiya_id = p_gamiya_id
      and m.user_id = p_user_id;
  if not found then
    raise exception using message = 'MEMBER_NOT_FOUND';
  end if;
  if v_role = 'organizer' then
    raise exception using message = 'CANNOT_REMOVE_ORGANIZER';
  end if;
  delete from public.memberships
    where gamiya_id = p_gamiya_id
      and user_id = p_user_id;
  insert into public.activity_events (gamiya_id, actor_id, event_type, payload)
  values (
    p_gamiya_id,
    v_actor_id,
    'member_removed',
    pg_catalog.jsonb_build_object('user_id', p_user_id)
  );
end;
$$;

create function private.cancel_gamiya_impl(
  p_gamiya_id uuid,
  p_now timestamptz default pg_catalog.now()
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_actor_id uuid := (select auth.uid());
  v_organizer_id uuid;
  v_status text;
  v_now timestamptz := coalesce(p_now, pg_catalog.now());
begin
  if v_actor_id is null then
    raise exception using message = 'NOT_AUTHENTICATED';
  end if;
  select g.organizer_id, g.status
    into v_organizer_id, v_status
    from public.gamiyas as g
    where g.id = p_gamiya_id
    for update;
  if not found then
    raise exception using message = 'GAMIYA_NOT_FOUND';
  end if;
  if v_organizer_id <> v_actor_id then
    raise exception using message = 'NOT_ORGANIZER';
  end if;
  if v_status = 'cancelled' then
    return;
  end if;
  if v_status <> 'draft' then
    raise exception using message = 'GAMIYA_NOT_DRAFT';
  end if;

  update public.gamiyas set status = 'cancelled' where id = p_gamiya_id;
  update public.invites
    set revoked_at = v_now
    where gamiya_id = p_gamiya_id
      and revoked_at is null;
  insert into public.activity_events (gamiya_id, actor_id, event_type, payload)
  values (p_gamiya_id, v_actor_id, 'gamiya_cancelled', '{}'::jsonb);
end;
$$;

create function public.cancel_gamiya(p_gamiya_id uuid)
returns void
language sql
security definer
set search_path = ''
as $$
  select private.cancel_gamiya_impl(p_gamiya_id, pg_catalog.now());
$$;

revoke all on function public.create_gamiya(text, bigint, text, date, text, integer)
  from public, anon, authenticated, service_role;
revoke all on function public.update_gamiya_draft(uuid, text, bigint, text, date, text, integer)
  from public, anon, authenticated, service_role;
revoke all on function public.create_invite(uuid, timestamptz)
  from public, anon, authenticated, service_role;
revoke all on function public.revoke_invite(uuid) from public, anon, authenticated, service_role;
revoke all on function public.join_gamiya(text) from public, anon, authenticated, service_role;
revoke all on function public.leave_gamiya(uuid) from public, anon, authenticated, service_role;
revoke all on function public.remove_member(uuid, uuid) from public, anon, authenticated, service_role;
revoke all on function public.cancel_gamiya(uuid) from public, anon, authenticated, service_role;
grant execute on function public.create_gamiya(text, bigint, text, date, text, integer)
  to authenticated;
grant execute on function public.update_gamiya_draft(uuid, text, bigint, text, date, text, integer)
  to authenticated;
grant execute on function public.create_invite(uuid, timestamptz) to authenticated;
grant execute on function public.revoke_invite(uuid) to authenticated;
grant execute on function public.join_gamiya(text) to authenticated;
grant execute on function public.leave_gamiya(uuid) to authenticated;
grant execute on function public.remove_member(uuid, uuid) to authenticated;
grant execute on function public.cancel_gamiya(uuid) to authenticated;

revoke all on function private.create_invite_impl(uuid, timestamptz, timestamptz)
  from public, anon, authenticated, service_role;
revoke all on function private.revoke_invite_impl(uuid, timestamptz)
  from public, anon, authenticated, service_role;
revoke all on function private.join_gamiya_impl(text, timestamptz)
  from public, anon, authenticated, service_role;
revoke all on function private.cancel_gamiya_impl(uuid, timestamptz)
  from public, anon, authenticated, service_role;

do $$
begin
  if not exists (
    select 1
    from pg_catalog.pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'memberships'
  ) then
    alter publication supabase_realtime add table public.memberships;
  end if;
end;
$$;

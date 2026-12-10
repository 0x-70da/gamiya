-- MVP 3 — persistent payout schedules and atomic gamiya start.

create table public.rounds (
  id uuid primary key default pg_catalog.gen_random_uuid(),
  gamiya_id uuid not null references public.gamiyas (id) on delete cascade,
  round_number integer not null check (round_number between 1 and 30),
  recipient_id uuid not null,
  due_date date not null,
  status text not null default 'upcoming'
    check (status in ('upcoming', 'active', 'completed')),
  unique (gamiya_id, round_number),
  unique (gamiya_id, id),
  unique (gamiya_id, recipient_id),
  foreign key (gamiya_id, recipient_id)
    references public.memberships (gamiya_id, user_id) on delete restrict
);

create index rounds_gamiya_due_date_idx
  on public.rounds (gamiya_id, due_date, round_number);

create table public.contributions (
  id uuid primary key default pg_catalog.gen_random_uuid(),
  gamiya_id uuid not null,
  round_id uuid not null,
  user_id uuid not null,
  amount bigint not null check (amount > 0),
  status text not null default 'pending'
    check (status in ('pending', 'claimed', 'confirmed')),
  unique (round_id, user_id),
  foreign key (gamiya_id, round_id)
    references public.rounds (gamiya_id, id) on delete cascade,
  foreign key (gamiya_id, user_id)
    references public.memberships (gamiya_id, user_id) on delete restrict
);

create index contributions_gamiya_round_idx
  on public.contributions (gamiya_id, round_id);
create index contributions_gamiya_user_idx
  on public.contributions (gamiya_id, user_id);

create table public.draw_records (
  id uuid primary key default pg_catalog.gen_random_uuid(),
  gamiya_id uuid not null unique references public.gamiyas (id) on delete cascade,
  seed bytea not null check (pg_catalog.octet_length(seed) = 32),
  algorithm text not null check (algorithm = 'sha256-seed-utf8-uuid-v1'),
  result_order uuid[] not null check (
    pg_catalog.cardinality(result_order) between 3 and 30
  ),
  created_at timestamptz not null default pg_catalog.now()
);

alter table public.rounds enable row level security;
alter table public.contributions enable row level security;
alter table public.draw_records enable row level security;

create policy "Gamiya members can read rounds"
  on public.rounds for select to authenticated
  using ((select private.is_gamiya_member(gamiya_id)));
create policy "Gamiya members can read contributions"
  on public.contributions for select to authenticated
  using ((select private.is_gamiya_member(gamiya_id)));
create policy "Gamiya members can read draw records"
  on public.draw_records for select to authenticated
  using ((select private.is_gamiya_member(gamiya_id)));

revoke all on table public.rounds, public.contributions, public.draw_records
  from public, anon, authenticated, service_role;
grant select on table public.rounds, public.contributions, public.draw_records
  to authenticated;

alter table public.memberships
  add constraint memberships_payout_position_positive
  check (payout_position is null or payout_position > 0);
create unique index memberships_gamiya_payout_position_idx
  on public.memberships (gamiya_id, payout_position)
  where payout_position is not null;

alter table public.activity_events
  drop constraint activity_events_event_type_check;
alter table public.activity_events
  add constraint activity_events_event_type_check check (
    event_type in (
      'gamiya_created',
      'gamiya_draft_updated',
      'invite_created',
      'invite_revoked',
      'member_joined',
      'member_left',
      'member_removed',
      'gamiya_cancelled',
      'payout_order_updated',
      'random_draw_generated',
      'gamiya_started'
    )
  );

create function private.compute_due_dates(
  p_start_date date,
  p_frequency text,
  p_n integer
)
returns date
language sql
immutable
set search_path = ''
as $$
  select case p_frequency
    when 'weekly' then p_start_date + ((p_n - 1) * 7)
    when 'biweekly' then p_start_date + ((p_n - 1) * 14)
    when 'monthly' then
      (p_start_date + ((p_n - 1) * interval '1 month'))::date
    else null
  end;
$$;

create function public.reorder_payout(p_gamiya_id uuid, p_user_ids uuid[])
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_actor_id uuid := (select auth.uid());
  v_organizer_id uuid;
  v_status text;
  v_mode text;
  v_member_count integer;
begin
  if v_actor_id is null then
    raise exception using message = 'NOT_AUTHENTICATED';
  end if;

  select g.organizer_id, g.status, g.payout_order_mode
    into v_organizer_id, v_status, v_mode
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
  if v_mode <> 'manual' then
    raise exception using message = 'INVALID_PAYOUT_ORDER_MODE';
  end if;

  perform 1
    from public.memberships as m
    where m.gamiya_id = p_gamiya_id
    for update;
  select pg_catalog.count(*)::integer
    into v_member_count
    from public.memberships as m
    where m.gamiya_id = p_gamiya_id;

  if p_user_ids is null
    or pg_catalog.cardinality(p_user_ids) <> v_member_count
    or (select pg_catalog.count(distinct submitted.user_id)
        from pg_catalog.unnest(p_user_ids) as submitted(user_id)) <> v_member_count
    or exists (
      select 1
      from pg_catalog.unnest(p_user_ids) as submitted(user_id)
      where not exists (
        select 1 from public.memberships as m
        where m.gamiya_id = p_gamiya_id and m.user_id = submitted.user_id
      )
    ) then
    raise exception using message = 'INVALID_PAYOUT_ORDER';
  end if;

  update public.memberships as m
    set payout_position = null
    where m.gamiya_id = p_gamiya_id;
  update public.memberships as m
    set payout_position = submitted.position::integer
    from pg_catalog.unnest(p_user_ids) with ordinality
      as submitted(user_id, position)
    where m.gamiya_id = p_gamiya_id
      and m.user_id = submitted.user_id;

  insert into public.activity_events (gamiya_id, actor_id, event_type, payload)
  values (
    p_gamiya_id,
    v_actor_id,
    'payout_order_updated',
    pg_catalog.jsonb_build_object('member_count', v_member_count)
  );
end;
$$;

create function public.start_gamiya(p_gamiya_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_actor_id uuid := (select auth.uid());
  v_organizer_id uuid;
  v_status text;
  v_mode text;
  v_frequency text;
  v_start_date date;
  v_amount bigint;
  v_member_count integer;
  v_seed bytea;
  v_order uuid[];
  v_draw_id uuid;
  v_algorithm constant text := 'sha256-seed-utf8-uuid-v1';
begin
  if v_actor_id is null then
    raise exception using message = 'NOT_AUTHENTICATED';
  end if;

  select g.organizer_id, g.status, g.payout_order_mode, g.frequency,
         g.start_date, g.contribution_amount
    into v_organizer_id, v_status, v_mode, v_frequency,
         v_start_date, v_amount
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

  perform 1
    from public.memberships as m
    where m.gamiya_id = p_gamiya_id
    for update;
  select pg_catalog.count(*)::integer
    into v_member_count
    from public.memberships as m
    where m.gamiya_id = p_gamiya_id;
  if v_member_count < 3 then
    raise exception using message = 'MINIMUM_MEMBERS_REQUIRED';
  end if;

  if v_mode = 'manual' then
    if (
      select pg_catalog.count(*)
      from public.memberships as m
      where m.gamiya_id = p_gamiya_id
        and m.payout_position between 1 and v_member_count
    ) <> v_member_count then
      raise exception using message = 'PAYOUT_ORDER_REQUIRED';
    end if;
    select pg_catalog.array_agg(m.user_id order by m.payout_position)
      into v_order
      from public.memberships as m
      where m.gamiya_id = p_gamiya_id;
  elsif v_mode = 'random' then
    v_seed := extensions.gen_random_bytes(32);
    select pg_catalog.array_agg(
      m.user_id order by
        extensions.digest(
          v_seed || pg_catalog.convert_to(m.user_id::text, 'UTF8'), 'sha256'
        ),
        m.user_id
    )
      into v_order
      from public.memberships as m
      where m.gamiya_id = p_gamiya_id;

    update public.memberships as m set payout_position = null
      where m.gamiya_id = p_gamiya_id;
    update public.memberships as m
      set payout_position = submitted.position::integer
      from pg_catalog.unnest(v_order) with ordinality
        as submitted(user_id, position)
      where m.gamiya_id = p_gamiya_id
        and m.user_id = submitted.user_id;

    insert into public.draw_records (gamiya_id, seed, algorithm, result_order)
    values (p_gamiya_id, v_seed, v_algorithm, v_order)
    returning id into v_draw_id;
    insert into public.activity_events (gamiya_id, actor_id, event_type, payload)
    values (
      p_gamiya_id,
      v_actor_id,
      'random_draw_generated',
      pg_catalog.jsonb_build_object('draw_record_id', v_draw_id, 'algorithm', v_algorithm)
    );
  else
    raise exception using message = 'INVALID_PAYOUT_ORDER_MODE';
  end if;

  insert into public.rounds (gamiya_id, round_number, recipient_id, due_date, status)
  select p_gamiya_id, ordered.position::integer, ordered.user_id,
         private.compute_due_dates(v_start_date, v_frequency, ordered.position::integer),
         case when ordered.position = 1 then 'active' else 'upcoming' end
    from pg_catalog.unnest(v_order) with ordinality
      as ordered(user_id, position);

  insert into public.contributions (gamiya_id, round_id, user_id, amount)
  select r.gamiya_id, r.id, m.user_id, v_amount
    from public.rounds as r
    join public.memberships as m on m.gamiya_id = r.gamiya_id
    where r.gamiya_id = p_gamiya_id;

  update public.gamiyas set status = 'active' where id = p_gamiya_id;
  insert into public.activity_events (gamiya_id, actor_id, event_type, payload)
  values (
    p_gamiya_id,
    v_actor_id,
    'gamiya_started',
    pg_catalog.jsonb_build_object(
      'round_count', v_member_count,
      'payout_order_mode', v_mode,
      'draw_record_id', v_draw_id
    )
  );
end;
$$;

revoke all on function private.compute_due_dates(date, text, integer)
  from public, anon, authenticated, service_role;
revoke all on function public.reorder_payout(uuid, uuid[])
  from public, anon, authenticated, service_role;
revoke all on function public.start_gamiya(uuid)
  from public, anon, authenticated, service_role;
grant execute on function public.reorder_payout(uuid, uuid[])
  to authenticated;
grant execute on function public.start_gamiya(uuid)
  to authenticated;

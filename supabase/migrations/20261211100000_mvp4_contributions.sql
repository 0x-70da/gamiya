-- MVP 4 — contribution claims, confirmations, and atomic round progression.

alter table public.contributions
  add column claimed_at timestamptz,
  add column confirmed_at timestamptz,
  add column confirmed_by uuid references public.profiles (id) on delete set null,
  add column rejected_at timestamptz,
  add column reject_reason text,
  add constraint contributions_claimed_state_check
    check ((status = 'pending') = (claimed_at is null)),
  add constraint contributions_confirmation_state_check
    check ((status = 'confirmed') = (confirmed_at is not null and confirmed_by is not null)),
  add constraint contributions_rejection_reason_length_check
    check (reject_reason is null or pg_catalog.length(pg_catalog.btrim(reject_reason)) between 1 and 500);

-- The inline MVP 3 check already owns this name; replace it so the status set
-- can evolve without a duplicate-constraint error.
alter table public.contributions drop constraint contributions_status_check;
alter table public.contributions
  add constraint contributions_status_check
    check (status in ('pending', 'claimed', 'confirmed'));

create index contributions_round_status_idx
  on public.contributions (round_id, status);
create index contributions_user_status_idx
  on public.contributions (user_id, status);

alter table public.activity_events
  drop constraint activity_events_event_type_check;
alter table public.activity_events
  add constraint activity_events_event_type_check check (
    event_type in (
      'gamiya_created', 'gamiya_draft_updated', 'invite_created',
      'invite_revoked', 'member_joined', 'member_left', 'member_removed',
      'gamiya_cancelled', 'payout_order_updated', 'random_draw_generated',
      'gamiya_started', 'contribution_claimed', 'contribution_rejected',
      'contribution_confirmed', 'round_completed', 'round_activated',
      'gamiya_completed'
    )
  );

create function public.claim_contribution(p_contribution_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_actor_id uuid := (select auth.uid());
  v_gamiya_id uuid;
  v_round_id uuid;
  v_owner_id uuid;
  v_status text;
  v_round_status text;
begin
  if v_actor_id is null then
    raise exception using message = 'NOT_AUTHENTICATED';
  end if;
  select c.gamiya_id, c.round_id into v_gamiya_id, v_round_id
  from public.contributions as c where c.id = p_contribution_id;
  if not found then raise exception using message = 'CONTRIBUTION_NOT_FOUND'; end if;
  perform 1 from public.gamiyas as g where g.id = v_gamiya_id for update;
  select r.status into v_round_status
  from public.rounds as r where r.id = v_round_id for update;
  select c.user_id, c.status into v_owner_id, v_status
  from public.contributions as c where c.id = p_contribution_id for update;
  if v_owner_id <> v_actor_id then
    raise exception using message = 'NOT_CONTRIBUTION_OWNER';
  end if;
  if v_round_status <> 'active' then
    raise exception using message = 'CONTRIBUTION_ROUND_NOT_ACTIVE';
  end if;
  if v_status <> 'pending' then
    raise exception using message = 'CONTRIBUTION_NOT_PENDING';
  end if;
  update public.contributions as c
    set status = 'claimed', claimed_at = pg_catalog.now(),
        rejected_at = null, reject_reason = null
    where c.id = p_contribution_id;
  insert into public.activity_events (gamiya_id, actor_id, event_type, payload)
  values (v_gamiya_id, v_actor_id, 'contribution_claimed',
          pg_catalog.jsonb_build_object('contribution_id', p_contribution_id));
end;
$$;

create function public.confirm_contribution(p_contribution_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_actor_id uuid := (select auth.uid());
  v_gamiya_id uuid;
  v_round_id uuid;
  v_round_number integer;
  v_recipient_id uuid;
  v_organizer_id uuid;
  v_owner_id uuid;
  v_status text;
  v_round_status text;
  v_next_round_id uuid;
begin
  if v_actor_id is null then
    raise exception using message = 'NOT_AUTHENTICATED';
  end if;
  select c.gamiya_id, c.round_id into v_gamiya_id, v_round_id
  from public.contributions as c where c.id = p_contribution_id;
  if not found then raise exception using message = 'CONTRIBUTION_NOT_FOUND'; end if;
  select g.organizer_id into v_organizer_id
  from public.gamiyas as g where g.id = v_gamiya_id for update;
  select r.round_number, r.recipient_id, r.status
    into v_round_number, v_recipient_id, v_round_status
  from public.rounds as r where r.id = v_round_id for update;
  select c.user_id, c.status into v_owner_id, v_status
  from public.contributions as c where c.id = p_contribution_id for update;
  if v_actor_id <> v_organizer_id and v_actor_id <> v_recipient_id then
    raise exception using message = 'NOT_PAYMENT_CONFIRMER';
  end if;
  if v_status = 'confirmed' then return; end if;
  if v_round_status <> 'active' then
    raise exception using message = 'CONTRIBUTION_ROUND_NOT_ACTIVE';
  end if;
  if v_status <> 'claimed' then
    raise exception using message = 'CONTRIBUTION_NOT_CLAIMED';
  end if;
  update public.contributions as c
    set status = 'confirmed', confirmed_at = pg_catalog.now(), confirmed_by = v_actor_id
    where c.id = p_contribution_id;
  insert into public.activity_events (gamiya_id, actor_id, event_type, payload)
  values (v_gamiya_id, v_actor_id, 'contribution_confirmed',
          pg_catalog.jsonb_build_object('contribution_id', p_contribution_id));

  if not exists (
    select 1 from public.contributions as c
    where c.round_id = v_round_id and c.status <> 'confirmed'
  ) then
    update public.rounds as r set status = 'completed' where r.id = v_round_id;
    insert into public.activity_events (gamiya_id, actor_id, event_type, payload)
    values (v_gamiya_id, v_actor_id, 'round_completed',
            pg_catalog.jsonb_build_object('round_number', v_round_number));
    select r.id into v_next_round_id
    from public.rounds as r
    where r.gamiya_id = v_gamiya_id and r.round_number = v_round_number + 1
    for update;
    if found then
      update public.rounds as r set status = 'active' where r.id = v_next_round_id;
      insert into public.activity_events (gamiya_id, actor_id, event_type, payload)
      values (v_gamiya_id, v_actor_id, 'round_activated',
              pg_catalog.jsonb_build_object('round_number', v_round_number + 1));
    else
      update public.gamiyas as g set status = 'completed' where g.id = v_gamiya_id;
      insert into public.activity_events (gamiya_id, actor_id, event_type, payload)
      values (v_gamiya_id, v_actor_id, 'gamiya_completed', '{}'::jsonb);
    end if;
  end if;
end;
$$;

create function public.reject_contribution(p_contribution_id uuid, p_reason text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_actor_id uuid := (select auth.uid());
  v_gamiya_id uuid;
  v_round_id uuid;
  v_recipient_id uuid;
  v_organizer_id uuid;
  v_status text;
  v_round_status text;
begin
  if v_actor_id is null then
    raise exception using message = 'NOT_AUTHENTICATED';
  end if;
  if p_reason is null or pg_catalog.length(pg_catalog.btrim(p_reason)) not between 1 and 500 then
    raise exception using message = 'INVALID_REJECTION_REASON';
  end if;
  select c.gamiya_id, c.round_id into v_gamiya_id, v_round_id
  from public.contributions as c where c.id = p_contribution_id;
  if not found then raise exception using message = 'CONTRIBUTION_NOT_FOUND'; end if;
  select g.organizer_id into v_organizer_id
  from public.gamiyas as g where g.id = v_gamiya_id for update;
  select r.recipient_id, r.status into v_recipient_id, v_round_status
  from public.rounds as r where r.id = v_round_id for update;
  select c.status into v_status
  from public.contributions as c where c.id = p_contribution_id for update;
  if v_actor_id <> v_organizer_id and v_actor_id <> v_recipient_id then
    raise exception using message = 'NOT_PAYMENT_CONFIRMER';
  end if;
  if v_round_status <> 'active' then
    raise exception using message = 'CONTRIBUTION_ROUND_NOT_ACTIVE';
  end if;
  if v_status <> 'claimed' then
    raise exception using message = 'CONTRIBUTION_NOT_CLAIMED';
  end if;
  update public.contributions as c
    set status = 'pending', claimed_at = null, rejected_at = pg_catalog.now(),
        reject_reason = pg_catalog.btrim(p_reason)
    where c.id = p_contribution_id;
  insert into public.activity_events (gamiya_id, actor_id, event_type, payload)
  values (v_gamiya_id, v_actor_id, 'contribution_rejected',
          pg_catalog.jsonb_build_object('contribution_id', p_contribution_id,
                                        'reason', pg_catalog.btrim(p_reason)));
end;
$$;

create function public.my_dues()
returns table (
  contribution_id uuid,
  gamiya_id uuid,
  gamiya_name text,
  round_id uuid,
  round_number integer,
  amount bigint,
  status text,
  due_date date,
  overdue boolean
)
language sql
stable
security invoker
set search_path = ''
as $$
  select c.id, c.gamiya_id, g.name, c.round_id, r.round_number,
         c.amount, c.status, r.due_date,
         r.due_date < (pg_catalog.now() at time zone 'Africa/Cairo')::date
  from public.contributions as c
  join public.rounds as r on r.id = c.round_id
  join public.gamiyas as g on g.id = c.gamiya_id
  where c.user_id = (select auth.uid())
    and c.status <> 'confirmed'
  order by r.due_date, g.name, r.round_number;
$$;

create view public.contribution_status
with (security_invoker = true)
as
select c.id as contribution_id, c.gamiya_id, c.round_id, c.user_id,
       c.amount, c.status, c.claimed_at, c.confirmed_at, c.confirmed_by,
       c.rejected_at, c.reject_reason, r.round_number, r.due_date,
       (c.status <> 'confirmed'
        and r.due_date < (pg_catalog.now() at time zone 'Africa/Cairo')::date) as overdue
from public.contributions as c
join public.rounds as r on r.id = c.round_id;

revoke all on public.contribution_status from public, anon;
grant select on public.contribution_status to authenticated;
revoke all on function public.claim_contribution(uuid) from public, anon, service_role;
revoke all on function public.confirm_contribution(uuid) from public, anon, service_role;
revoke all on function public.reject_contribution(uuid, text) from public, anon, service_role;
revoke all on function public.my_dues() from public, anon, service_role;
grant execute on function public.claim_contribution(uuid) to authenticated;
grant execute on function public.confirm_contribution(uuid) to authenticated;
grant execute on function public.reject_contribution(uuid, text) to authenticated;
grant execute on function public.my_dues() to authenticated;

do $$
begin
  if not exists (
    select 1 from pg_catalog.pg_publication_tables
    where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'rounds'
  ) then
    alter publication supabase_realtime add table public.rounds;
  end if;
  if not exists (
    select 1 from pg_catalog.pg_publication_tables
    where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'contributions'
  ) then
    alter publication supabase_realtime add table public.contributions;
  end if;
end;
$$;

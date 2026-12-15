-- MVP 6 — transparency: activity feed pagination, member statements, ledger export.

create index activity_events_feed_idx
  on public.activity_events (gamiya_id, created_at desc, id desc);

create function public.activity_feed(
  p_gamiya_id uuid,
  p_before_created_at timestamptz default null,
  p_before_id uuid default null,
  p_limit integer default 30
)
returns table (
  id uuid,
  gamiya_id uuid,
  actor_id uuid,
  actor_name text,
  event_type text,
  payload jsonb,
  created_at timestamptz
)
language plpgsql
stable
security invoker
set search_path = ''
as $$
declare
  v_actor_id uuid;
  v_limit integer;
begin
  v_actor_id = (select auth.uid());
  if v_actor_id is null then
    raise exception using message = 'NOT_AUTHENTICATED';
  end if;
  if not exists (select 1 from public.gamiyas as g where g.id = p_gamiya_id) then
    raise exception using message = 'GAMIYA_NOT_FOUND';
  end if;
  if not exists (
    select 1 from public.memberships as m
    where m.gamiya_id = p_gamiya_id and m.user_id = v_actor_id
  ) then
    raise exception using message = 'NOT_MEMBER';
  end if;
  if p_limit is not null and p_limit < 1 then
    raise exception using message = 'INVALID_LIMIT';
  end if;
  v_limit = least(100, greatest(1, coalesce(p_limit, 30)));

  return query
    select e.id, e.gamiya_id, e.actor_id, p.display_name, e.event_type,
           e.payload, e.created_at
    from public.activity_events as e
    left join public.profiles as p on p.id = e.actor_id
    where e.gamiya_id = p_gamiya_id
      and (
        p_before_created_at is null
        or (e.created_at, e.id) < (p_before_created_at, p_before_id)
      )
    order by e.created_at desc, e.id desc
    limit v_limit;
end;
$$;

create function public.member_statement(p_gamiya_id uuid)
returns table (
  user_id uuid,
  display_name text,
  role text,
  paid_count bigint,
  paid_amount bigint,
  pending_count bigint,
  pending_amount bigint,
  to_receive_count bigint,
  to_receive_amount bigint,
  next_receive_due date
)
language plpgsql
stable
security invoker
set search_path = ''
as $$
declare
  v_actor_id uuid;
  v_amount bigint;
begin
  v_actor_id = (select auth.uid());
  if v_actor_id is null then
    raise exception using message = 'NOT_AUTHENTICATED';
  end if;
  if not exists (select 1 from public.gamiyas as g where g.id = p_gamiya_id) then
    raise exception using message = 'GAMIYA_NOT_FOUND';
  end if;
  if not exists (
    select 1 from public.memberships as m
    where m.gamiya_id = p_gamiya_id and m.user_id = v_actor_id
  ) then
    raise exception using message = 'NOT_MEMBER';
  end if;
  select g.contribution_amount into v_amount
  from public.gamiyas as g where g.id = p_gamiya_id;

  return query
    with paid as (
      select c.user_id, pg_catalog.count(*) as cnt,
             pg_catalog.coalesce(pg_catalog.sum(c.amount), 0) as total
      from public.contributions as c
      where c.gamiya_id = p_gamiya_id and c.status = 'confirmed'
      group by c.user_id
    ),
    pending as (
      select c.user_id, pg_catalog.count(*) as cnt,
             pg_catalog.coalesce(pg_catalog.sum(c.amount), 0) as total
      from public.contributions as c
      where c.gamiya_id = p_gamiya_id and c.status in ('pending', 'claimed')
      group by c.user_id
    ),
    receiving as (
      select r.recipient_id, pg_catalog.count(*) as cnt,
             pg_catalog.min(r.due_date) as next_due
      from public.rounds as r
      where r.gamiya_id = p_gamiya_id and r.status <> 'completed'
      group by r.recipient_id
    )
    select m.user_id, pr.display_name, m.role,
           pg_catalog.coalesce(paid.cnt, 0),
           pg_catalog.coalesce(paid.total, 0),
           pg_catalog.coalesce(pending.cnt, 0),
           pg_catalog.coalesce(pending.total, 0),
           pg_catalog.coalesce(receiving.cnt, 0),
           pg_catalog.coalesce(receiving.cnt, 0) * v_amount,
           receiving.next_due
    from public.memberships as m
    join public.profiles as pr on pr.id = m.user_id
    left join paid on paid.user_id = m.user_id
    left join pending on pending.user_id = m.user_id
    left join receiving on receiving.recipient_id = m.user_id
    where m.gamiya_id = p_gamiya_id
    order by m.role desc, pr.display_name;
end;
$$;

create function public.ledger_export(p_gamiya_id uuid)
returns table (
  round_number integer,
  due_date date,
  payer_id uuid,
  payer_name text,
  recipient_id uuid,
  recipient_name text,
  amount bigint,
  status text,
  claimed_at timestamptz,
  confirmed_at timestamptz
)
language plpgsql
stable
security invoker
set search_path = ''
as $$
declare
  v_actor_id uuid;
  v_organizer_id uuid;
begin
  v_actor_id = (select auth.uid());
  if v_actor_id is null then
    raise exception using message = 'NOT_AUTHENTICATED';
  end if;
  select g.organizer_id into v_organizer_id
  from public.gamiyas as g where g.id = p_gamiya_id;
  if not found then
    raise exception using message = 'GAMIYA_NOT_FOUND';
  end if;
  if v_organizer_id <> v_actor_id then
    raise exception using message = 'NOT_ORGANIZER';
  end if;

  return query
    select r.round_number, r.due_date,
           c.user_id, payer.display_name,
           r.recipient_id, recipient.display_name,
           c.amount, c.status, c.claimed_at, c.confirmed_at
    from public.contributions as c
    join public.rounds as r on r.id = c.round_id
    join public.profiles as payer on payer.id = c.user_id
    join public.profiles as recipient on recipient.id = r.recipient_id
    where c.gamiya_id = p_gamiya_id
    order by r.round_number, payer.display_name;
end;
$$;

revoke all on function public.activity_feed(uuid, timestamptz, uuid, integer) from public, anon, service_role;
revoke all on function public.member_statement(uuid) from public, anon, service_role;
revoke all on function public.ledger_export(uuid) from public, anon, service_role;
grant execute on function public.activity_feed(uuid, timestamptz, uuid, integer) to authenticated;
grant execute on function public.member_statement(uuid) to authenticated;
grant execute on function public.ledger_export(uuid) to authenticated;

-- MVP 6 fix: coalesce needs bigint literals for bigint totals/counts.

create or replace function public.member_statement(p_gamiya_id uuid)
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
  if not exists (
    select 1 from public.memberships as m
    where m.gamiya_id = p_gamiya_id and m.user_id = v_actor_id
  ) then
    raise exception using message = 'NOT_MEMBER';
  end if;
  if not exists (select 1 from public.gamiyas as g where g.id = p_gamiya_id) then
    raise exception using message = 'GAMIYA_NOT_FOUND';
  end if;
  select g.contribution_amount into v_amount
  from public.gamiyas as g where g.id = p_gamiya_id;

  return query
    with paid as (
      select c.user_id, pg_catalog.count(*) as cnt,
             pg_catalog.coalesce(pg_catalog.sum(c.amount)::bigint, 0::bigint) as total
      from public.contributions as c
      where c.gamiya_id = p_gamiya_id and c.status = 'confirmed'
      group by c.user_id
    ),
    pending as (
      select c.user_id, pg_catalog.count(*) as cnt,
             pg_catalog.coalesce(pg_catalog.sum(c.amount)::bigint, 0::bigint) as total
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
           pg_catalog.coalesce(paid.cnt, 0::bigint),
           pg_catalog.coalesce(paid.total, 0::bigint),
           pg_catalog.coalesce(pending.cnt, 0::bigint),
           pg_catalog.coalesce(pending.total, 0::bigint),
           pg_catalog.coalesce(receiving.cnt, 0::bigint),
           pg_catalog.coalesce(receiving.cnt, 0::bigint) * v_amount,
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

revoke all on function public.member_statement(uuid) from public, anon, service_role;
grant execute on function public.member_statement(uuid) to authenticated;

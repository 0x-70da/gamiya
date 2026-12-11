-- MVP 4 follow-up: return the retained rejection reason from my_dues()
-- so the home dues list can present a rejected claim as rejected.

drop function public.my_dues();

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
  overdue boolean,
  reject_reason text
)
language sql
stable
security invoker
set search_path = ''
as $$
  select c.id, c.gamiya_id, g.name, c.round_id, r.round_number,
         c.amount, c.status, r.due_date,
         r.due_date < (pg_catalog.now() at time zone 'Africa/Cairo')::date,
         c.reject_reason
  from public.contributions as c
  join public.rounds as r on r.id = c.round_id
  join public.gamiyas as g on g.id = c.gamiya_id
  where c.user_id = (select auth.uid())
    and c.status <> 'confirmed'
  order by r.due_date, g.name, r.round_number;
$$;

revoke all on function public.my_dues() from public, anon, service_role;
grant execute on function public.my_dues() to authenticated;

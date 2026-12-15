-- MVP 7 fix: coalesce is a keyword construct, not a pg_catalog function.

create or replace function public.my_data_export()
returns jsonb
language plpgsql
stable
security invoker
set search_path = ''
as $$
declare
  v_actor_id uuid;
begin
  v_actor_id = (select auth.uid());
  if v_actor_id is null then
    raise exception using message = 'NOT_AUTHENTICATED';
  end if;
  return pg_catalog.jsonb_build_object(
    'exported_at', pg_catalog.now(),
    'profile', (
      select pg_catalog.to_jsonb(p.*) from public.profiles as p where p.id = v_actor_id
    ),
    'memberships', (
      select coalesce(pg_catalog.jsonb_agg(pg_catalog.to_jsonb(m.*)), '[]'::jsonb)
      from public.memberships as m where m.user_id = v_actor_id
    ),
    'contributions', (
      select coalesce(pg_catalog.jsonb_agg(pg_catalog.to_jsonb(c.*)), '[]'::jsonb)
      from public.contributions as c where c.user_id = v_actor_id
    ),
    'notifications', (
      select coalesce(pg_catalog.jsonb_agg(pg_catalog.to_jsonb(n.*)), '[]'::jsonb)
      from public.notifications as n where n.user_id = v_actor_id
    ),
    'device_token_count', (
      select pg_catalog.count(*) from public.device_tokens as t where t.user_id = v_actor_id
    ),
    'preferences', (
      select pg_catalog.to_jsonb(pref.*) from public.notification_preferences as pref
      where pref.user_id = v_actor_id
    )
  );
end;
$$;

revoke all on function public.my_data_export() from public, anon, service_role;
grant execute on function public.my_data_export() to authenticated;

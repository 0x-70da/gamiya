-- Test-only cleanup access: the test helper deletes only child rows belonging
-- to IDs created by that test before deleting its parent gamiya.
grant select, delete on table public.rounds, public.contributions, public.draw_records
  to service_role;

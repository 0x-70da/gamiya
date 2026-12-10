-- Service-role test helpers may remove only the gamiya IDs they created.
-- Cascades clean up that gamiya's memberships, invites, and activity events.
grant delete on table public.gamiyas to service_role;

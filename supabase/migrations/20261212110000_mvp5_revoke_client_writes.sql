-- MVP 5 follow-up: Supabase default privileges grant writes to authenticated
-- on new public tables; business tables are read-only for API roles (all
-- mutations go through the MVP 5 RPCs).

revoke insert, update, delete on public.device_tokens from authenticated;
revoke insert, update, delete on public.notifications from authenticated;
revoke insert, update, delete on public.notification_preferences from authenticated;

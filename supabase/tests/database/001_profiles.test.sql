-- MVP 1 — profile schema, RLS, and API privileges.

begin;

select plan(14);

select has_table('public', 'profiles', 'profiles table exists');

select ok(
  (select c.relrowsecurity from pg_class c where c.oid = 'public.profiles'::regclass),
  'profiles has row level security enabled'
);

select ok(
  exists (
    select 1
    from pg_policy
    where polrelid = 'public.profiles'::regclass
      and polcmd = 'r'
      and polroles = array[(select oid from pg_roles where rolname = 'authenticated')]
  ),
  'authenticated users have a SELECT policy'
);

select ok(
  exists (
    select 1
    from pg_policy
    where polrelid = 'public.profiles'::regclass
      and polcmd = 'w'
      and polroles = array[(select oid from pg_roles where rolname = 'authenticated')]
      and polqual is not null
      and polwithcheck is not null
  ),
  'authenticated users have an UPDATE policy with USING and WITH CHECK'
);

select ok(
  exists (
    select 1
    from pg_trigger
    where tgrelid = 'auth.users'::regclass
      and tgname = 'on_auth_user_created'
      and not tgisinternal
  ),
  'auth user insert trigger is installed'
);

select ok(
  (select prosecdef from pg_proc where oid = 'public.handle_new_user()'::regprocedure),
  'profile creation trigger is SECURITY DEFINER'
);

select ok(
  exists (
    select 1
    from pg_proc,
      unnest(proconfig) as setting
    where oid = 'public.handle_new_user()'::regprocedure
      and setting = 'search_path=""'
  ),
  'profile creation trigger has an empty search_path'
);

select ok(
  not has_function_privilege('anon', 'public.handle_new_user()', 'EXECUTE')
    and not has_function_privilege('authenticated', 'public.handle_new_user()', 'EXECUTE')
    and not has_function_privilege('service_role', 'public.handle_new_user()', 'EXECUTE'),
  'API roles cannot execute the profile creation trigger'
);

select ok(
  not has_table_privilege('anon', 'public.profiles', 'SELECT')
    and not has_table_privilege('anon', 'public.profiles', 'INSERT')
    and not has_table_privilege('anon', 'public.profiles', 'UPDATE')
    and not has_table_privilege('anon', 'public.profiles', 'DELETE'),
  'anon has no profile table privileges'
);

select ok(
  has_table_privilege('authenticated', 'public.profiles', 'SELECT'),
  'authenticated users can select profiles'
);

select ok(
  has_column_privilege('authenticated', 'public.profiles', 'display_name', 'UPDATE')
    and has_column_privilege('authenticated', 'public.profiles', 'phone', 'UPDATE')
    and has_column_privilege('authenticated', 'public.profiles', 'locale', 'UPDATE'),
  'authenticated users can update only profile fields'
);

select ok(
  not has_table_privilege('authenticated', 'public.profiles', 'INSERT')
    and not has_table_privilege('authenticated', 'public.profiles', 'DELETE'),
  'authenticated users cannot insert or delete profile rows'
);

select ok(
  not has_column_privilege('authenticated', 'public.profiles', 'id', 'UPDATE')
    and not has_column_privilege('authenticated', 'public.profiles', 'created_at', 'UPDATE')
    and not has_column_privilege('authenticated', 'public.profiles', 'updated_at', 'UPDATE'),
  'authenticated users cannot update profile identity or timestamps'
);

select ok(
  exists (
    select 1
    from pg_trigger
    where tgrelid = 'public.profiles'::regclass
      and tgname = 'on_profile_updated'
      and not tgisinternal
  ),
  'profile updated_at is maintained by a database trigger'
);

select * from finish();

rollback;

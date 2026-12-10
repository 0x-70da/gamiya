-- Keep self and co-member profile visibility in one SELECT policy.

drop policy "Gamiya members can read co-member profiles" on public.profiles;

alter policy "Users can read their own profile" on public.profiles
  using (
    (select auth.uid()) = id
    or (select private.shares_gamiya_with(id))
  );

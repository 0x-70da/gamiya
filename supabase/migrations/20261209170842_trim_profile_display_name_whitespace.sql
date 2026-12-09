-- Trim ASCII whitespace around user-provided display names before validation.

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_display_name text;
begin
  v_display_name := btrim(coalesce(new.raw_user_meta_data ->> 'display_name', ''), E' \t\n\r\f\v');

  if char_length(v_display_name) not between 1 and 80 then
    raise exception using message = 'PROFILE_DISPLAY_NAME_REQUIRED';
  end if;

  insert into public.profiles (id, display_name)
  values (new.id, v_display_name);

  return new;
end;
$$;
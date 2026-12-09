-- Keep profile names trimmed regardless of whether they came from Auth or an update.

alter table public.profiles
  drop constraint profiles_display_name_check;

alter table public.profiles
  add constraint profiles_display_name_check
  check (
    display_name = pg_catalog.btrim(display_name, E' \t\n\r\f\v')
    and pg_catalog.char_length(display_name) between 1 and 80
  );
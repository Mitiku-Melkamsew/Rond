-- Rond: split user names (first_name, last_name) and consistent lowercase DB normalization.

alter table public.users
  add column if not exists first_name text not null default '',
  add column if not exists last_name  text not null default '';

create or replace function public.normalize_db_text(p_raw text) returns text
language sql immutable set search_path = '' as $$
  select lower(btrim(regexp_replace(coalesce(p_raw, ''), '\s+', ' ', 'g')))
$$;

-- Backfill existing users cleanly before attaching triggers.
update public.users
   set name       = public.normalize_db_text(name),
       first_name = split_part(public.normalize_db_text(name), ' ', 1),
       last_name  = btrim(substr(
         public.normalize_db_text(name),
         length(split_part(public.normalize_db_text(name), ' ', 1)) + 1
       ));

update public.places
   set name = public.normalize_db_text(name);

create or replace function public.users_sync_names() returns trigger
language plpgsql set search_path = '' as $$
declare
  v_first text := public.normalize_db_text(new.first_name);
  v_last  text := public.normalize_db_text(new.last_name);
  v_full  text := public.normalize_db_text(new.name);
begin
  if v_first <> '' or v_last <> '' then
    new.first_name := v_first;
    new.last_name  := v_last;
    new.name       := btrim(v_first || ' ' || v_last);
  else
    new.name       := v_full;
    new.first_name := split_part(v_full, ' ', 1);
    new.last_name  := btrim(substr(v_full, length(split_part(v_full, ' ', 1)) + 1));
  end if;
  return new;
end $$;

create trigger users_sync_names
  before insert or update on public.users
  for each row execute function public.users_sync_names();

create or replace function public.places_normalize_name() returns trigger
language plpgsql set search_path = '' as $$
begin
  new.name := public.normalize_db_text(new.name);
  return new;
end $$;

create trigger places_normalize_name
  before insert or update on public.places
  for each row execute function public.places_normalize_name();

grant update (first_name, last_name, name, phone, has_smartphone, is_general_admin, is_active)
  on public.users to authenticated;

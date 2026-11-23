-- Rond: helper functions, integrity triggers, row-level security and grants (SRS section 6).
-- The server is authoritative: the app only hides controls, it never replaces these rules.

-- ---------------------------------------------------------------- helpers
-- SECURITY DEFINER so policies can look up roles without recursing into RLS.

create function public.current_app_user_id() returns uuid
language sql stable security definer set search_path = '' as $$
  select u.id from public.users u where u.auth_user_id = auth.uid() and u.is_active
$$;

create function public.is_general_admin() returns boolean
language sql stable security definer set search_path = '' as $$
  select coalesce(
    (select u.is_general_admin from public.users u where u.auth_user_id = auth.uid() and u.is_active),
    false)
$$;

create function public.is_coordinator_of(p_place uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1
    from public.memberships m
    join public.users u on u.id = m.user_id
    where u.auth_user_id = auth.uid() and u.is_active
      and m.place_id = p_place and m.is_coordinator)
$$;

-- GA has every capability in every place (SRS section 6)
create function public.can_manage_place(p_place uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select public.is_general_admin() or public.is_coordinator_of(p_place)
$$;

-- ---------------------------------------------------------------- integrity triggers
-- Triggers skip the role checks when there is no JWT (auth.uid() is null): that is the
-- service role, the SQL editor or a migration, never an app user.

-- At least one active general admin must always exist.
create function public.protect_last_admin() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if old.is_general_admin and old.is_active
     and (not new.is_general_admin or not new.is_active)
     and not exists (
       select 1 from public.users u
       where u.id <> old.id and u.is_general_admin and u.is_active) then
    raise exception 'At least one active general admin must exist';
  end if;
  return new;
end $$;
create trigger users_protect_last_admin
  before update on public.users
  for each row execute function public.protect_last_admin();

-- Only a GA renames a place (coordinators may edit slots and rotation settings).
create function public.places_restrict_rename() returns trigger
language plpgsql set search_path = '' as $$
begin
  if auth.uid() is not null
     and new.name is distinct from old.name
     and not public.is_general_admin() then
    raise exception 'Only a general admin can rename a place';
  end if;
  return new;
end $$;
create trigger places_restrict_rename
  before update on public.places
  for each row execute function public.places_restrict_rename();

-- Membership rules: fixed slot belongs to the same place; only a GA changes coordinator roles.
create function public.memberships_validate() returns trigger
language plpgsql set search_path = '' as $$
declare
  slot_place uuid;
begin
  if new.fixed_slot_id is not null then
    select s.place_id into slot_place from public.place_slots s where s.id = new.fixed_slot_id;
    if slot_place is distinct from new.place_id then
      raise exception 'Fixed slot must belong to the same place';
    end if;
  end if;

  if tg_op = 'UPDATE' and (new.place_id <> old.place_id or new.user_id <> old.user_id) then
    raise exception 'A membership cannot be moved to another place or user';
  end if;

  if auth.uid() is not null and not public.is_general_admin() then
    if tg_op = 'INSERT' and new.is_coordinator then
      raise exception 'Only a general admin can change coordinator roles';
    end if;
    if tg_op = 'UPDATE' and new.is_coordinator is distinct from old.is_coordinator then
      raise exception 'Only a general admin can change coordinator roles';
    end if;
  end if;
  return new;
end $$;
create trigger memberships_validate
  before insert or update on public.memberships
  for each row execute function public.memberships_validate();

-- ---------------------------------------------------------------- grants
-- Newer Supabase projects need explicit grants for the Data API. Anonymous users get nothing.

revoke all on all tables in schema public from anon;
revoke all on all functions in schema public from anon;

grant usage on schema public to authenticated;
grant select on all tables in schema public to authenticated;
grant insert, update, delete on
  public.places, public.place_slots, public.memberships,
  public.shifts, public.shift_guards, public.announcements
  to authenticated;
-- users are created by the create-user Edge Function (service role) and never deleted (deactivate).
grant update (name, phone, has_smartphone, is_general_admin, is_active) on public.users to authenticated;

grant all on all tables in schema public to service_role;

-- ---------------------------------------------------------------- row-level security
alter table public.users         enable row level security;
alter table public.places        enable row level security;
alter table public.place_slots   enable row level security;
alter table public.memberships   enable row level security;
alter table public.shifts        enable row level security;
alter table public.shift_guards  enable row level security;
alter table public.announcements enable row level security;

-- Read: every active, logged-in user can read everything (assumption A-3).
create policy users_select         on public.users         for select to authenticated using ((select public.current_app_user_id()) is not null);
create policy places_select        on public.places        for select to authenticated using ((select public.current_app_user_id()) is not null);
create policy place_slots_select   on public.place_slots   for select to authenticated using ((select public.current_app_user_id()) is not null);
create policy memberships_select   on public.memberships   for select to authenticated using ((select public.current_app_user_id()) is not null);
create policy shifts_select        on public.shifts        for select to authenticated using ((select public.current_app_user_id()) is not null);
create policy shift_guards_select  on public.shift_guards  for select to authenticated using ((select public.current_app_user_id()) is not null);
create policy announcements_select on public.announcements for select to authenticated using ((select public.current_app_user_id()) is not null);

-- users: GA edits (column grants limit which columns).
create policy users_update on public.users for update to authenticated
  using ((select public.is_general_admin()))
  with check ((select public.is_general_admin()));

-- places: GA creates and deletes; GA or coordinator edits (rename is GA-only via trigger).
create policy places_insert on public.places for insert to authenticated
  with check ((select public.is_general_admin()));
create policy places_update on public.places for update to authenticated
  using (public.can_manage_place(id)) with check (public.can_manage_place(id));
create policy places_delete on public.places for delete to authenticated
  using ((select public.is_general_admin()));

-- slots
create policy place_slots_insert on public.place_slots for insert to authenticated
  with check (public.can_manage_place(place_id));
create policy place_slots_update on public.place_slots for update to authenticated
  using (public.can_manage_place(place_id)) with check (public.can_manage_place(place_id));
create policy place_slots_delete on public.place_slots for delete to authenticated
  using (public.can_manage_place(place_id));

-- memberships: coordinators manage their own place; only a GA removes a coordinator.
create policy memberships_insert on public.memberships for insert to authenticated
  with check (public.can_manage_place(place_id));
create policy memberships_update on public.memberships for update to authenticated
  using (public.can_manage_place(place_id)) with check (public.can_manage_place(place_id));
create policy memberships_delete on public.memberships for delete to authenticated
  using ((select public.is_general_admin()) or (public.can_manage_place(place_id) and not is_coordinator));

-- shifts: GA or coordinator; shifts that have ended are read-only (SHF-4).
create policy shifts_insert on public.shifts for insert to authenticated
  with check (public.can_manage_place(place_id) and end_at > now());
create policy shifts_update on public.shifts for update to authenticated
  using (public.can_manage_place(place_id) and end_at > now())
  with check (public.can_manage_place(place_id) and end_at > now());
create policy shifts_delete on public.shifts for delete to authenticated
  using (public.can_manage_place(place_id) and end_at > now());

create policy shift_guards_insert on public.shift_guards for insert to authenticated
  with check (exists (
    select 1 from public.shifts s
    where s.id = shift_id and public.can_manage_place(s.place_id) and s.end_at > now()));
create policy shift_guards_delete on public.shift_guards for delete to authenticated
  using (exists (
    select 1 from public.shifts s
    where s.id = shift_id and public.can_manage_place(s.place_id) and s.end_at > now()));

-- announcements: GA posts anywhere (including all places); a coordinator only in own place.
create policy announcements_insert on public.announcements for insert to authenticated
  with check (
    created_by = (select public.current_app_user_id())
    and ((place_id is null and (select public.is_general_admin()))
         or (place_id is not null and public.can_manage_place(place_id))));
create policy announcements_update on public.announcements for update to authenticated
  using ((place_id is null and (select public.is_general_admin()))
         or (place_id is not null and public.can_manage_place(place_id)))
  with check ((place_id is null and (select public.is_general_admin()))
         or (place_id is not null and public.can_manage_place(place_id)));
create policy announcements_delete on public.announcements for delete to authenticated
  using ((place_id is null and (select public.is_general_admin()))
         or (place_id is not null and public.can_manage_place(place_id)));

-- app_settings: everyone reads, only a GA changes the time zone.
alter table public.app_settings enable row level security;
create policy app_settings_select on public.app_settings for select to authenticated
  using ((select public.current_app_user_id()) is not null);
create policy app_settings_update on public.app_settings for update to authenticated
  using ((select public.is_general_admin())) with check ((select public.is_general_admin()));
grant update (time_zone) on public.app_settings to authenticated;

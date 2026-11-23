-- Rond: core schema (SRS section 5).
-- All times are timestamptz (UTC). Phone numbers are stored normalized: digits only.

create table public.users (
  id               uuid primary key default gen_random_uuid(),
  auth_user_id     uuid unique references auth.users (id) on delete set null,
  name             text not null check (length(trim(name)) > 0),
  phone            text not null unique check (phone ~ '^[0-9]{6,15}$'),
  is_general_admin boolean not null default false,
  has_smartphone   boolean not null default false,
  is_active        boolean not null default true,
  created_at       timestamptz not null default now(),
  updated_at       timestamptz not null default now(),
  -- a general admin must be able to log in
  check (not is_general_admin or auth_user_id is not null)
);

create table public.places (
  id                   uuid primary key default gen_random_uuid(),
  name                 text not null check (length(trim(name)) > 0),
  guards_per_slot      integer not null default 1 check (guards_per_slot >= 1),
  rotation_anchor_date date not null default current_date,
  created_at           timestamptz not null default now(),
  updated_at           timestamptz not null default now()
);

create table public.place_slots (
  id               uuid primary key default gen_random_uuid(),
  place_id         uuid not null references public.places (id) on delete cascade,
  position         integer not null check (position >= 0),
  start_time       time not null,
  start_day_offset smallint not null default 0 check (start_day_offset in (0, 1)),
  duration_minutes integer not null check (duration_minutes between 1 and 1440),
  created_at       timestamptz not null default now(),
  updated_at       timestamptz not null default now(),
  unique (place_id, position)
);

create table public.memberships (
  id             uuid primary key default gen_random_uuid(),
  place_id       uuid not null references public.places (id) on delete cascade,
  user_id        uuid not null references public.users (id) on delete cascade,
  is_coordinator boolean not null default false,
  is_guard       boolean not null default false,
  rotation_order integer check (rotation_order >= 0),
  fixed_slot_id  uuid references public.place_slots (id) on delete set null,
  created_at     timestamptz not null default now(),
  updated_at     timestamptz not null default now(),
  unique (place_id, user_id),
  -- rotation_order and fixed_slot_id apply only to guards (MEM-2)
  check (is_guard or (rotation_order is null and fixed_slot_id is null)),
  -- a fixed guard takes no rotation position (BR-2)
  check (fixed_slot_id is null or rotation_order is null)
);

-- rotation_order is unique per place among rotating guards
create unique index memberships_rotation_order_uq
  on public.memberships (place_id, rotation_order)
  where rotation_order is not null;

create table public.shifts (
  id         uuid primary key default gen_random_uuid(),
  place_id   uuid not null references public.places (id) on delete cascade,
  -- the slot and night this shift came from; null for a shift created by hand
  slot_id    uuid references public.place_slots (id) on delete set null,
  night_date date,
  start_at   timestamptz not null,
  end_at     timestamptz not null,
  source     text not null default 'manual' check (source in ('generated', 'manual')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (end_at > start_at)
);
-- a slot has at most one shift per night, so regeneration never duplicates an edited shift
create unique index shifts_slot_night_uq on public.shifts (slot_id, night_date) where slot_id is not null;
create index shifts_place_start_idx on public.shifts (place_id, start_at);
create index shifts_time_idx on public.shifts (start_at, end_at);

create table public.shift_guards (
  shift_id   uuid not null references public.shifts (id) on delete cascade,
  user_id    uuid not null references public.users (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (shift_id, user_id)
);
create index shift_guards_user_idx on public.shift_guards (user_id);

create table public.announcements (
  id         uuid primary key default gen_random_uuid(),
  place_id   uuid references public.places (id) on delete cascade, -- null = all places
  title      text not null check (length(trim(title)) between 1 and 100),
  body       text not null check (length(body) <= 2000),
  created_by uuid references public.users (id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index announcements_place_idx on public.announcements (place_id, created_at desc);

-- keep updated_at fresh
create function public.set_updated_at() returns trigger
language plpgsql set search_path = '' as $$
begin
  new.updated_at := now();
  return new;
end $$;

create trigger users_set_updated_at         before update on public.users         for each row execute function public.set_updated_at();
create trigger places_set_updated_at        before update on public.places        for each row execute function public.set_updated_at();
create trigger place_slots_set_updated_at   before update on public.place_slots   for each row execute function public.set_updated_at();
create trigger memberships_set_updated_at   before update on public.memberships   for each row execute function public.set_updated_at();
create trigger shifts_set_updated_at        before update on public.shifts        for each row execute function public.set_updated_at();
create trigger announcements_set_updated_at before update on public.announcements for each row execute function public.set_updated_at();

-- single-row community settings (A-1: one time zone for everyone)
create table public.app_settings (
  id         boolean primary key default true check (id),
  time_zone  text not null default 'Africa/Nairobi' check (length(trim(time_zone)) > 0), -- IANA name, e.g. 'Africa/Nairobi'
  updated_at timestamptz not null default now()
);
insert into public.app_settings default values;
create trigger app_settings_set_updated_at before update on public.app_settings for each row execute function public.set_updated_at();

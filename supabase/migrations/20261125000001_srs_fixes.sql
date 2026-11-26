-- Rond: SRS alignment fixes for slot overlap, fixed-slot deletion promotion,
-- and hardening replace_generated_shifts against in-progress shifts and cross-place slots.

-- SRS 3.1: Slots of one place MUST NOT overlap on the same night.
create function public.place_slots_check_overlap() returns trigger
language plpgsql set search_path = '' as $$
declare
  v_start integer := new.start_day_offset * 1440
                     + extract(hour from new.start_time)::integer * 60
                     + extract(minute from new.start_time)::integer;
  v_end   integer := v_start + new.duration_minutes;
begin
  if exists (
    select 1
      from public.place_slots s
     where s.place_id = new.place_id
       and s.id <> new.id
       and (s.start_day_offset * 1440
            + extract(hour from s.start_time)::integer * 60
            + extract(minute from s.start_time)::integer) < v_end
       and v_start < (s.start_day_offset * 1440
                      + extract(hour from s.start_time)::integer * 60
                      + extract(minute from s.start_time)::integer
                      + s.duration_minutes)
  ) then
    raise exception 'Place slots must not overlap on the same night';
  end if;
  return new;
end $$;

create trigger place_slots_check_overlap
  before insert or update on public.place_slots
  for each row execute function public.place_slots_check_overlap();

-- MEM-1 / BR-2: Deleting a slot makes guards fixed to it rotating with valid rotation_order values.
create function public.place_slots_promote_fixed_guards() returns trigger
language plpgsql security definer set search_path = '' as $$
declare
  v_next integer;
begin
  select coalesce(max(m.rotation_order), -1) + 1
    into v_next
    from public.memberships m
   where m.place_id = old.place_id
     and m.rotation_order is not null;

  with promoted as (
    select m.id,
           v_next + row_number() over (order by m.created_at, m.id) - 1 as new_order
      from public.memberships m
     where m.fixed_slot_id = old.id
       and m.is_guard
  )
  update public.memberships m
     set fixed_slot_id = null,
         rotation_order = p.new_order
    from promoted p
   where m.id = p.id;

  return old;
end $$;

create trigger place_slots_promote_fixed_guards
  before delete on public.place_slots
  for each row execute function public.place_slots_promote_fixed_guards();

-- ROT-1, ROT-2: Guard against deleting in-progress shifts and cross-place slot_ids.
create or replace function public.replace_generated_shifts(
  p_place  uuid,
  p_from   timestamptz,
  p_to     timestamptz,
  p_shifts jsonb
) returns void
language plpgsql security invoker set search_path = '' as $$
declare
  s    jsonb;
  v_id uuid;
begin
  if not public.can_manage_place(p_place) then
    raise exception 'Not allowed' using errcode = '42501';
  end if;

  if exists (
    select 1
      from jsonb_array_elements(coalesce(p_shifts, '[]'::jsonb)) as elem
     where (elem ->> 'slot_id') is not null
       and not exists (
         select 1
           from public.place_slots ps
          where ps.id = (elem ->> 'slot_id')::uuid
            and ps.place_id = p_place
       )
  ) then
    raise exception 'Slot does not belong to this place' using errcode = '42501';
  end if;

  delete from public.shifts
   where place_id = p_place
     and source = 'generated'
     and start_at >= greatest(p_from, now())
     and start_at < p_to
     and end_at > now();

  for s in select * from jsonb_array_elements(coalesce(p_shifts, '[]'::jsonb)) loop
    v_id := null;
    insert into public.shifts (place_id, slot_id, night_date, start_at, end_at, source)
    values (p_place,
            (s ->> 'slot_id')::uuid,
            (s ->> 'night_date')::date,
            (s ->> 'start_at')::timestamptz,
            (s ->> 'end_at')::timestamptz,
            'generated')
    on conflict (slot_id, night_date) where slot_id is not null do nothing
    returning id into v_id;

    if v_id is not null then
      insert into public.shift_guards (shift_id, user_id)
      select v_id, g::uuid
        from jsonb_array_elements_text(coalesce(s -> 'guard_ids', '[]'::jsonb)) as g;
    end if;
  end loop;
end $$;

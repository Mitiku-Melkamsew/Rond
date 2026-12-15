create function public.replace_place_slots(
  p_place uuid,
  p_slots jsonb
) returns void
language plpgsql security invoker set search_path = '' as $$
declare
  s             jsonb;
  v_slot        uuid;
  v_position    integer := 0;
  v_start       time;
  v_day_offset  smallint;
  v_duration    integer;
  v_slot_ids    uuid[];
  v_fixed       jsonb;
  v_shift_slots jsonb;
begin
  if not public.can_manage_place(p_place) then
    raise exception 'Not allowed' using errcode = '42501';
  end if;

  perform 1
    from public.places
   where id = p_place
   for update;
  if not found then
    raise exception 'Place not found' using errcode = 'P0002';
  end if;

  if jsonb_typeof(coalesce(p_slots, '[]'::jsonb)) <> 'array' then
    raise exception 'Slots must be an array' using errcode = '22023';
  end if;

  if jsonb_array_length(coalesce(p_slots, '[]'::jsonb)) = 0 then
    raise exception 'At least one slot is required' using errcode = '22023';
  end if;

  if exists (
    select 1
      from jsonb_array_elements(coalesce(p_slots, '[]'::jsonb)) as elem
     where nullif(elem ->> 'id', '') is not null
     group by (elem ->> 'id')::uuid
    having count(*) > 1
  ) then
    raise exception 'Duplicate slot id' using errcode = '22023';
  end if;

  if exists (
    select 1
      from jsonb_array_elements(coalesce(p_slots, '[]'::jsonb)) as elem
     where nullif(elem ->> 'id', '') is not null
       and not exists (
         select 1
           from public.place_slots ps
          where ps.id = (elem ->> 'id')::uuid
            and ps.place_id = p_place
       )
  ) then
    raise exception 'Slot does not belong to this place' using errcode = '42501';
  end if;

  select coalesce(array_agg((elem ->> 'id')::uuid), '{}'::uuid[])
    into v_slot_ids
    from jsonb_array_elements(coalesce(p_slots, '[]'::jsonb)) as elem
   where nullif(elem ->> 'id', '') is not null;

  select coalesce(
           jsonb_agg(
             jsonb_build_object(
               'membership_id', m.id,
               'slot_id', m.fixed_slot_id
             )
           ),
           '[]'::jsonb
         )
    into v_fixed
    from public.memberships m
   where m.place_id = p_place
     and m.fixed_slot_id = any(v_slot_ids);

  select coalesce(
           jsonb_agg(
             jsonb_build_object(
               'shift_id', sh.id,
               'slot_id', sh.slot_id
             )
           ),
           '[]'::jsonb
         )
    into v_shift_slots
    from public.shifts sh
   where sh.place_id = p_place
     and sh.slot_id = any(v_slot_ids);

  delete from public.place_slots
   where place_id = p_place;

  for s in
    select elem
      from jsonb_array_elements(coalesce(p_slots, '[]'::jsonb))
           with ordinality as entries(elem, ordinal)
     order by ordinal
  loop
    v_slot := nullif(s ->> 'id', '')::uuid;
    v_start := (s ->> 'start_time')::time;
    v_day_offset := (s ->> 'start_day_offset')::smallint;
    v_duration := (s ->> 'duration_minutes')::integer;

    if v_slot is null then
      insert into public.place_slots (
        place_id, position, start_time, start_day_offset, duration_minutes
      )
      values (
        p_place, v_position, v_start, v_day_offset, v_duration
      )
      returning id into v_slot;
    else
      insert into public.place_slots (
        id, place_id, position, start_time, start_day_offset, duration_minutes
      )
      values (
        v_slot, p_place, v_position, v_start, v_day_offset, v_duration
      );
    end if;

    v_position := v_position + 1;
  end loop;

  for s in select * from jsonb_array_elements(v_fixed) loop
    update public.memberships
       set fixed_slot_id = (s ->> 'slot_id')::uuid,
           rotation_order = null
     where id = (s ->> 'membership_id')::uuid
       and place_id = p_place;
  end loop;

  for s in select * from jsonb_array_elements(v_shift_slots) loop
    update public.shifts
       set slot_id = (s ->> 'slot_id')::uuid
     where id = (s ->> 'shift_id')::uuid
       and place_id = p_place;
  end loop;
end $$;

revoke all on function public.replace_place_slots(uuid, jsonb) from public, anon;
grant execute on function public.replace_place_slots(uuid, jsonb) to authenticated;

notify pgrst, 'reload schema';

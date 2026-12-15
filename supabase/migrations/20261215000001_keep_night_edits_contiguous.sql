create or replace function public.replace_generated_shifts(
  p_place            uuid,
  p_from             timestamptz,
  p_to               timestamptz,
  p_shifts           jsonb,
  p_overwrite_manual boolean default false
) returns void
language plpgsql security invoker set search_path = '' as $$
declare
  s             jsonb;
  v_id          uuid;
  v_tz           text;
  v_slot         uuid;
  v_st           timestamptz;
  v_end          timestamptz;
  v_src          text;
  v_night        date;
  v_previous_night date;
  v_floor        timestamptz;
  v_updated      integer;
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

  select coalesce(a.time_zone, 'Africa/Addis_Ababa')
    into v_tz
    from public.app_settings a
   limit 1;
  v_tz := coalesce(v_tz, 'Africa/Addis_Ababa');

  delete from public.shifts sh
   where sh.place_id = p_place
     and (p_overwrite_manual or sh.source = 'generated')
     and sh.end_at > now()
     and (
       (sh.start_at >= greatest(p_from, now()) and sh.start_at < p_to)
       or (
         sh.start_at > now()
         and sh.slot_id is not null
         and exists (
           select 1
             from jsonb_array_elements(coalesce(p_shifts, '[]'::jsonb)) as elem
            where (elem ->> 'slot_id') is not null
              and (elem ->> 'slot_id')::uuid = sh.slot_id
              and (((sh.start_at at time zone v_tz) - interval '12 hours')::date)
                  = ((((elem ->> 'start_at')::timestamptz at time zone v_tz) - interval '12 hours')::date)
         )
       )
     );

  for s in select * from jsonb_array_elements(coalesce(p_shifts, '[]'::jsonb)) loop
    v_slot := (s ->> 'slot_id')::uuid;
    v_st   := (s ->> 'start_at')::timestamptz;
    v_end  := (s ->> 'end_at')::timestamptz;
    v_src  := coalesce(nullif(s ->> 'source', ''), 'generated');
    if v_src not in ('generated', 'manual') then
      raise exception 'Invalid shift source' using errcode = '22023';
    end if;

    v_night := (((v_st at time zone v_tz) - interval '12 hours')::date);
    if v_night is distinct from v_previous_night then
      v_floor := null;
      if p_overwrite_manual then
        select max(sh.end_at)
          into v_floor
          from public.shifts sh
         where sh.place_id = p_place
           and sh.start_at < now()
           and sh.end_at > now()
           and (((sh.start_at at time zone v_tz) - interval '12 hours')::date) = v_night;
      end if;
      v_previous_night := v_night;
    end if;

    if p_overwrite_manual and v_st < now() and v_end > now() then
      update public.shifts sh
         set end_at = v_end
       where sh.place_id = p_place
         and sh.start_at < now()
         and sh.end_at > now()
         and (((sh.start_at at time zone v_tz) - interval '12 hours')::date) = v_night;
      get diagnostics v_updated = row_count;
      if v_updated > 0 then
        v_floor := v_end;
      end if;
      continue;
    end if;

    if p_overwrite_manual and v_st < now() then
      continue;
    end if;

    if p_overwrite_manual and v_floor is not null and v_st < v_floor then
      v_end := v_end + (v_floor - v_st);
      v_st := v_floor;
    end if;

    if not p_overwrite_manual and v_slot is not null and exists (
      select 1
        from public.shifts ex
       where ex.place_id = p_place
         and ex.slot_id = v_slot
         and (((ex.start_at at time zone v_tz) - interval '12 hours')::date)
             = (((v_st at time zone v_tz) - interval '12 hours')::date)
    ) then
      continue;
    end if;

    insert into public.shifts (place_id, slot_id, start_at, end_at, source)
    values (p_place, v_slot, v_st, v_end, v_src)
    returning id into v_id;

    insert into public.shift_guards (shift_id, user_id)
    select v_id, g::uuid
      from jsonb_array_elements_text(coalesce(s -> 'guard_ids', '[]'::jsonb)) as g;

    if p_overwrite_manual then
      v_floor := v_end;
    end if;
  end loop;
end $$;

revoke all on function public.replace_generated_shifts(uuid, timestamptz, timestamptz, jsonb, boolean) from public, anon;
grant execute on function public.replace_generated_shifts(uuid, timestamptz, timestamptz, jsonb, boolean) to authenticated;

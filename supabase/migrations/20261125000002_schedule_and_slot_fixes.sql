-- Rond: atomic slot reordering RPC and stale future generated-shift replacement.

create or replace function public.reorder_place_slots(
  p_place    uuid,
  p_slot_ids uuid[]
) returns void
language plpgsql security invoker set search_path = '' as $$
declare
  v_total   integer;
  v_matched integer;
begin
  if not public.can_manage_place(p_place) then
    raise exception 'Not allowed' using errcode = '42501';
  end if;

  select count(*) into v_total
    from public.place_slots
   where place_id = p_place;

  select count(distinct x.id) into v_matched
    from unnest(coalesce(p_slot_ids, '{}'::uuid[])) as x(id)
    join public.place_slots ps
      on ps.id = x.id and ps.place_id = p_place;

  if v_matched <> v_total or coalesce(array_length(p_slot_ids, 1), 0) <> v_total then
    raise exception 'Must include all slots of this place' using errcode = '42501';
  end if;

  -- Defer uniqueness conflicts by staging through offset positions in two statements.
  update public.place_slots
     set position = position + 1000000
   where place_id = p_place;

  with ord as (
    select id, row_number() over () - 1 as new_pos
      from unnest(p_slot_ids) with ordinality as u(id, ord_idx)
     order by ord_idx
  )
  update public.place_slots ps
     set position = ord.new_pos
    from ord
   where ps.id = ord.id
     and ps.place_id = p_place;
end $$;

revoke all on function public.reorder_place_slots(uuid, uuid[]) from public, anon;
grant execute on function public.reorder_place_slots(uuid, uuid[]) to authenticated;

-- Also remove stale unstarted 'generated' shifts matching incoming (slot_id, night_date)
-- even if the slot's wall-clock time changed enough to push its old start_at outside [p_from, p_to).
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

  delete from public.shifts sh
   where sh.place_id = p_place
     and sh.source = 'generated'
     and sh.end_at > now()
     and (
       (sh.start_at >= greatest(p_from, now()) and sh.start_at < p_to)
       or (
         sh.start_at > now()
         and sh.slot_id is not null
         and sh.night_date is not null
         and exists (
           select 1
             from jsonb_array_elements(coalesce(p_shifts, '[]'::jsonb)) as elem
            where (elem ->> 'slot_id')::uuid = sh.slot_id
              and (elem ->> 'night_date')::date = sh.night_date
         )
       )
     );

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

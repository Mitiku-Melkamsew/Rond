-- Rond: atomic shift operations (SRS SHF-2, ROT-1, ROT-2).
-- Both functions are SECURITY INVOKER, so row-level security (and the 'ended shifts are
-- read-only' rule) still applies. Each call runs in one transaction: all or nothing.

-- Save one shift: new times and the full list of guards, marked manual (SHF-2).
create function public.save_shift(
  p_shift_id  uuid,
  p_start_at  timestamptz,
  p_end_at    timestamptz,
  p_guard_ids uuid[]
) returns void
language plpgsql security invoker set search_path = '' as $$
declare
  v_updated integer;
begin
  update public.shifts
     set start_at = p_start_at, end_at = p_end_at, source = 'manual'
   where id = p_shift_id;
  get diagnostics v_updated = row_count;
  if v_updated = 0 then
    raise exception 'Shift not found or not editable' using errcode = '42501';
  end if;

  delete from public.shift_guards
   where shift_id = p_shift_id
     and not (user_id = any (coalesce(p_guard_ids, '{}'::uuid[])));

  insert into public.shift_guards (shift_id, user_id)
  select p_shift_id, g from unnest(coalesce(p_guard_ids, '{}'::uuid[])) as g
  on conflict do nothing;
end $$;

-- Replace generated shifts of one place in a date range (ROT-2).
-- p_shifts: [{ "slot_id": uuid, "night_date": "YYYY-MM-DD", "start_at": ts, "end_at": ts,
--              "guard_ids": [uuid, ...] }, ...]
-- Manual shifts and shifts that already ended are never touched. A slot and night that
-- already has a shift (for example a manual one) gets no second shift.
create function public.replace_generated_shifts(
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

  delete from public.shifts
   where place_id = p_place and source = 'generated'
     and start_at >= p_from and start_at < p_to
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

revoke all on function public.save_shift(uuid, timestamptz, timestamptz, uuid[]) from public, anon;
revoke all on function public.replace_generated_shifts(uuid, timestamptz, timestamptz, jsonb) from public, anon;
grant execute on function public.save_shift(uuid, timestamptz, timestamptz, uuid[]) to authenticated;
grant execute on function public.replace_generated_shifts(uuid, timestamptz, timestamptz, jsonb) to authenticated;

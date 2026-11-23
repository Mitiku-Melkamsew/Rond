-- Rond: one-call snapshot for sync (SRS SYN-1).
-- Returns everything the app needs as ONE jsonb document, so the phone can replace its local
-- copy atomically. A single jsonb value also avoids the Data API's per-request row limit.
-- SECURITY INVOKER: row-level security still applies to the caller.

create function public.get_snapshot(
  p_from timestamptz default null,
  p_to   timestamptz default null
) returns jsonb
language plpgsql stable security invoker set search_path = '' as $$
declare
  v_from timestamptz := coalesce(p_from, now() - interval '1 day');
  v_to   timestamptz := coalesce(p_to,   now() + interval '30 days');
  result jsonb;
begin
  if (select public.current_app_user_id()) is null then
    raise exception 'Not authorized' using errcode = '42501';
  end if;

  select jsonb_build_object(
    'synced_at',   now(),
    'window_from', v_from,
    'window_to',   v_to,
    'current_user_id', (select public.current_app_user_id()),
    'app_settings', (select to_jsonb(a) - 'id' from public.app_settings a limit 1),
    'users',        coalesce((select jsonb_agg(to_jsonb(u) - 'auth_user_id' order by u.name) from public.users u), '[]'::jsonb),
    'places',       coalesce((select jsonb_agg(to_jsonb(p) order by p.name) from public.places p), '[]'::jsonb),
    'place_slots',  coalesce((select jsonb_agg(to_jsonb(s) order by s.place_id, s.position) from public.place_slots s), '[]'::jsonb),
    'memberships',  coalesce((select jsonb_agg(to_jsonb(m)) from public.memberships m), '[]'::jsonb),
    'shifts',       coalesce((select jsonb_agg(to_jsonb(sh) order by sh.start_at)
                              from public.shifts sh
                              where sh.end_at >= v_from and sh.start_at <= v_to), '[]'::jsonb),
    'shift_guards', coalesce((select jsonb_agg(to_jsonb(sg))
                              from public.shift_guards sg
                              join public.shifts sh on sh.id = sg.shift_id
                              where sh.end_at >= v_from and sh.start_at <= v_to), '[]'::jsonb),
    'announcements', coalesce((select jsonb_agg(to_jsonb(a) order by a.created_at desc) from public.announcements a), '[]'::jsonb)
  ) into result;

  return result;
end $$;

revoke all on function public.get_snapshot(timestamptz, timestamptz) from public, anon;
grant execute on function public.get_snapshot(timestamptz, timestamptz) to authenticated;

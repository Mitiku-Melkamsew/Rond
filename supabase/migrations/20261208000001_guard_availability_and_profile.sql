-- Guard self-service unavailability (return date + optional reason),
-- separate from admin account deactivation (is_active).

alter table public.users
  add column if not exists unavailable_until timestamptz,
  add column if not exists unavailable_reason text;

create or replace function public.set_my_availability(
  p_until  timestamptz default null,
  p_reason text        default null
) returns void
language plpgsql security definer set search_path = '' as $$
declare
  v_user_id uuid := public.current_app_user_id();
  v_reason  text := nullif(trim(coalesce(p_reason, '')), '');
begin
  if v_user_id is null then
    raise exception 'Not authorized' using errcode = '42501';
  end if;

  if p_until is null then
    v_reason := null;
  end if;

  update public.users
     set unavailable_until  = p_until,
         unavailable_reason = v_reason,
         updated_at         = now()
   where id = v_user_id;
end $$;

revoke all on function public.set_my_availability(timestamptz, text) from public, anon;
grant execute on function public.set_my_availability(timestamptz, text) to authenticated;

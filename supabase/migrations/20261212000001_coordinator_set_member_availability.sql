-- AVL-3: Allow coordinators (for members of their place) and GAs to set another
-- member's availability (return date + optional reason).

create or replace function public.set_user_availability(
  p_user_id uuid,
  p_until timestamptz,
  p_reason text default null
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_actor uuid := public.current_app_user_id();
  v_reason text := nullif(trim(coalesce(p_reason, '')), '');
  v_allowed boolean := false;
begin
  if v_actor is null then
    raise exception 'Not authenticated' using errcode = '42501';
  end if;

  if v_reason is not null and v_reason not in ('sick', 'travel', 'work', 'family', 'other') then
    raise exception 'Invalid availability reason' using errcode = '22023';
  end if;

  select (
    public.is_general_admin()
    or v_actor = p_user_id
    or exists (
      select 1
      from public.memberships c
      join public.memberships t on t.place_id = c.place_id
      where c.user_id = v_actor
        and c.is_coordinator = true
        and t.user_id = p_user_id
    )
  ) into v_allowed;

  if not v_allowed then
    raise exception 'Not authorized to update member availability' using errcode = '42501';
  end if;

  update public.users
     set unavailable_until  = p_until,
         unavailable_reason = case when p_until is null then null else v_reason end,
         updated_at         = now()
   where id = p_user_id;
end;
$$;

revoke all on function public.set_user_availability(uuid, timestamptz, text) from public, anon;
grant execute on function public.set_user_availability(uuid, timestamptz, text) to authenticated;

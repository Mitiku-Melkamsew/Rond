-- Rond: row-level security and integrity tests (pgTAP). Run with: supabase test db
begin;
create extension if not exists pgtap with schema extensions;
select plan(11);

-- ---------------------------------------------------------------- fixtures (as superuser)
insert into auth.users (id, email) values
  ('20000000-0000-0000-0000-000000000001', 'ga@rond.local'),
  ('20000000-0000-0000-0000-000000000002', 'coorda@rond.local'),
  ('20000000-0000-0000-0000-000000000003', 'guarda@rond.local'),
  ('20000000-0000-0000-0000-000000000004', 'coordb@rond.local');

insert into public.users (id, auth_user_id, name, phone, is_general_admin, has_smartphone) values
  ('10000000-0000-0000-0000-000000000001', '20000000-0000-0000-0000-000000000001', 'GA',     '0911000001', true,  true),
  ('10000000-0000-0000-0000-000000000002', '20000000-0000-0000-0000-000000000002', 'CoordA', '0911000002', false, true),
  ('10000000-0000-0000-0000-000000000003', '20000000-0000-0000-0000-000000000003', 'GuardA', '0911000003', false, true),
  ('10000000-0000-0000-0000-000000000004', '20000000-0000-0000-0000-000000000004', 'CoordB', '0911000004', false, true);

insert into public.places (id, name) values
  ('30000000-0000-0000-0000-000000000001', 'Place A'),
  ('30000000-0000-0000-0000-000000000002', 'Place B');

insert into public.memberships (id, place_id, user_id, is_coordinator, is_guard) values
  ('50000000-0000-0000-0000-000000000001', '30000000-0000-0000-0000-000000000001', '10000000-0000-0000-0000-000000000003', false, true),
  ('50000000-0000-0000-0000-000000000002', '30000000-0000-0000-0000-000000000001', '10000000-0000-0000-0000-000000000002', true,  false),
  ('50000000-0000-0000-0000-000000000003', '30000000-0000-0000-0000-000000000002', '10000000-0000-0000-0000-000000000004', true,  false);

insert into public.shifts (id, place_id, start_at, end_at) values
  ('40000000-0000-0000-0000-000000000001', '30000000-0000-0000-0000-000000000001', now() + interval '1 hour',  now() + interval '3 hours'),
  ('40000000-0000-0000-0000-000000000002', '30000000-0000-0000-0000-000000000001', now() - interval '5 hours', now() - interval '3 hours'),
  ('40000000-0000-0000-0000-000000000003', '30000000-0000-0000-0000-000000000002', now() + interval '1 hour',  now() + interval '3 hours');

-- ---------------------------------------------------------------- guard cannot edit
select set_config('request.jwt.claims', '{"sub":"20000000-0000-0000-0000-000000000003","role":"authenticated"}', true);
set local role authenticated;
update public.shifts set end_at = end_at + interval '1 hour' where id = '40000000-0000-0000-0000-000000000001';
select is(jsonb_array_length(public.get_snapshot() -> 'places'), 2, 'guard can read the snapshot with all places');
reset role;
select is((select end_at from public.shifts where id = '40000000-0000-0000-0000-000000000001'),
          now() + interval '3 hours', 'guard cannot edit a shift');

-- ---------------------------------------------------------------- coordinator of B cannot edit place A
select set_config('request.jwt.claims', '{"sub":"20000000-0000-0000-0000-000000000004","role":"authenticated"}', true);
set local role authenticated;
update public.shifts set end_at = end_at + interval '1 hour' where id = '40000000-0000-0000-0000-000000000001';
reset role;
select is((select end_at from public.shifts where id = '40000000-0000-0000-0000-000000000001'),
          now() + interval '3 hours', 'coordinator of another place cannot edit this place');

-- ---------------------------------------------------------------- coordinator of A
select set_config('request.jwt.claims', '{"sub":"20000000-0000-0000-0000-000000000002","role":"authenticated"}', true);
set local role authenticated;
update public.shifts set end_at = end_at + interval '1 hour' where id = '40000000-0000-0000-0000-000000000001';
update public.shifts set end_at = end_at + interval '1 hour' where id = '40000000-0000-0000-0000-000000000002';
reset role;
select is((select end_at from public.shifts where id = '40000000-0000-0000-0000-000000000001'),
          now() + interval '4 hours', 'coordinator can edit a future shift in own place');
select is((select end_at from public.shifts where id = '40000000-0000-0000-0000-000000000002'),
          now() - interval '3 hours', 'a shift that has ended is read-only');

set local role authenticated;
select throws_ok(
  $$update public.memberships set is_coordinator = true where id = '50000000-0000-0000-0000-000000000001'$$,
  'Only a general admin can change coordinator roles',
  'coordinator cannot grant the coordinator role');
select throws_ok(
  $$insert into public.announcements (place_id, title, body, created_by)
    values (null, 'All', 'x', '10000000-0000-0000-0000-000000000002')$$,
  '42501',
  'new row violates row-level security policy for table "announcements"',
  'coordinator cannot post to all places');
select lives_ok(
  $$insert into public.announcements (place_id, title, body, created_by)
    values ('30000000-0000-0000-0000-000000000001', 'Mine', 'x', '10000000-0000-0000-0000-000000000002')$$,
  'coordinator can post to own place');
reset role;

-- ---------------------------------------------------------------- general admin can edit anywhere
select set_config('request.jwt.claims', '{"sub":"20000000-0000-0000-0000-000000000001","role":"authenticated"}', true);
set local role authenticated;
update public.shifts set end_at = end_at + interval '1 hour' where id = '40000000-0000-0000-0000-000000000003';
reset role;
select is((select end_at from public.shifts where id = '40000000-0000-0000-0000-000000000003'),
          now() + interval '4 hours', 'general admin can edit a shift in any place');

-- ---------------------------------------------------------------- last admin and anonymous access
select throws_ok(
  $$update public.users set is_general_admin = false where id = '10000000-0000-0000-0000-000000000001'$$,
  'At least one active general admin must exist',
  'the last general admin cannot be removed');

set local role anon;
select throws_ok(
  $$select * from public.places$$,
  '42501',
  'permission denied for table places',
  'anonymous users cannot read anything');
reset role;

select * from finish();
rollback;

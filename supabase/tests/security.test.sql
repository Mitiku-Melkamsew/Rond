-- Rond: row-level security and integrity tests (pgTAP). Run with: supabase test db
begin;
create extension if not exists pgtap with schema extensions;
select plan(34);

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

-- ---------------------------------------------------------------- RPCs, slots overlap, and fixed-slot deletion (TDD)
insert into public.place_slots (id, place_id, position, start_time, start_day_offset, duration_minutes) values
  ('60000000-0000-0000-0000-000000000001', '30000000-0000-0000-0000-000000000001', 0, '03:00:00', 0, 120),
  ('60000000-0000-0000-0000-000000000002', '30000000-0000-0000-0000-000000000002', 0, '03:00:00', 0, 120);

insert into public.shifts (id, place_id, slot_id, start_at, end_at, source) values
  ('40000000-0000-0000-0000-000000000004', '30000000-0000-0000-0000-000000000001', '60000000-0000-0000-0000-000000000001', now() + interval '2 days', now() + interval '2 days 2 hours', 'manual'),
  ('40000000-0000-0000-0000-000000000005', '30000000-0000-0000-0000-000000000001', null, now() - interval '30 minutes', now() + interval '90 minutes', 'generated'),
  ('40000000-0000-0000-0000-000000000006', '30000000-0000-0000-0000-000000000001', '60000000-0000-0000-0000-000000000001', now() + interval '3 days', now() + interval '3 days 2 hours', 'generated'),
  ('40000000-0000-0000-0000-000000000007', '30000000-0000-0000-0000-000000000001', null, now() - interval '3 hours', now() - interval '2 hours', 'manual');

-- coordinator of B cannot call shift RPCs on place A
select set_config('request.jwt.claims', '{"sub":"20000000-0000-0000-0000-000000000004","role":"authenticated"}', true);
set local role authenticated;
select throws_ok(
  $$select public.save_shift('40000000-0000-0000-0000-000000000001', now() + interval '1 hour', now() + interval '3 hours', array['10000000-0000-0000-0000-000000000003']::uuid[])$$,
  '42501',
  'Shift not found or not editable',
  'SHF-2 coordinator of another place cannot call save_shift');
select throws_ok(
  $$select public.replace_generated_shifts('30000000-0000-0000-0000-000000000001', now(), now() + interval '5 days', '[]'::jsonb)$$,
  '42501',
  'Not allowed',
  'ROT-1 coordinator of another place cannot call replace_generated_shifts');
reset role;

-- coordinator of A uses save_shift, replace_generated_shifts, and slot edits
select set_config('request.jwt.claims', '{"sub":"20000000-0000-0000-0000-000000000002","role":"authenticated"}', true);
set local role authenticated;
select public.save_shift(
  '40000000-0000-0000-0000-000000000001',
  now() + interval '1 hour',
  now() + interval '5 hours',
  array['10000000-0000-0000-0000-000000000003']::uuid[]
);
reset role;
select is(
  (select source || ':' || (select count(*)::text from public.shift_guards where shift_id = '40000000-0000-0000-0000-000000000001')
   from public.shifts where id = '40000000-0000-0000-0000-000000000001'),
  'manual:1',
  'SHF-2 save_shift sets manual source and assigns guards');

set local role authenticated;
select throws_ok(
  $$select public.save_shift('40000000-0000-0000-0000-000000000002', now() - interval '5 hours', now() - interval '2 hours', '{}'::uuid[])$$,
  '42501',
  'Shift not found or not editable',
  'SHF-4 save_shift rejects ended shift');

select throws_ok(
  $$select public.replace_generated_shifts(
      '30000000-0000-0000-0000-000000000001',
      now(),
      now() + interval '5 days',
      jsonb_build_array(jsonb_build_object(
        'slot_id', '60000000-0000-0000-0000-000000000002',
        'start_at', now() + interval '3 days',
        'end_at', now() + interval '3 days 2 hours',
        'guard_ids', '[]'::jsonb
      ))
    )$$,
  '42501',
  'Slot does not belong to this place',
  'replace_generated_shifts rejects slot from another place');

select public.replace_generated_shifts(
  '30000000-0000-0000-0000-000000000001',
  now() - interval '1 hour',
  now() + interval '5 days',
  jsonb_build_array(
    jsonb_build_object(
      'slot_id', '60000000-0000-0000-0000-000000000001',
      'start_at', now() + interval '2 days',
      'end_at', now() + interval '2 days 2 hours',
      'guard_ids', '[]'::jsonb
    ),
    jsonb_build_object(
      'slot_id', '60000000-0000-0000-0000-000000000001',
      'start_at', now() + interval '3 days',
      'end_at', now() + interval '3 days 2 hours',
      'guard_ids', jsonb_build_array('10000000-0000-0000-0000-000000000003')
    )
  )
);
select public.replace_generated_shifts(
  '30000000-0000-0000-0000-000000000001',
  now() - interval '4 hours',
  now() + interval '1 hour',
  jsonb_build_array(jsonb_build_object(
    'slot_id', null,
    'start_at', now() - interval '3 hours',
    'end_at', now() - interval '2 hours',
    'source', 'manual',
    'guard_ids', '[]'::jsonb
  )),
  true
);
reset role;
select is(
  (select count(*)::int from public.shifts where id in ('40000000-0000-0000-0000-000000000004', '40000000-0000-0000-0000-000000000005')),
  2,
  'ROT-1/ROT-2 replace_generated_shifts preserves manual and in-progress shifts');
select is(
  (select count(*)::int
     from public.shifts
    where place_id = '30000000-0000-0000-0000-000000000001'
      and start_at >= now() - interval '4 hours'
      and start_at < now()
      and source = 'manual'),
  1,
  'night edit does not reinsert ended shifts');

set local role authenticated;
select public.replace_generated_shifts(
  '30000000-0000-0000-0000-000000000001',
  now() - interval '4 hours',
  now() + interval '4 hours',
  jsonb_build_array(
    jsonb_build_object(
      'slot_id', null,
      'start_at', now() - interval '30 minutes',
      'end_at', now() + interval '30 minutes',
      'source', 'manual',
      'guard_ids', '[]'::jsonb
    ),
    jsonb_build_object(
      'slot_id', null,
      'start_at', now() + interval '30 minutes',
      'end_at', now() + interval '2 hours',
      'source', 'manual',
      'guard_ids', '[]'::jsonb
    )
  ),
  true
);
reset role;
select is(
  (select end_at from public.shifts where id = '40000000-0000-0000-0000-000000000005'),
  now() + interval '30 minutes',
  'night edit updates the end of the in-progress shift to its edited boundary'
);
select is(
  (select count(*)::int
     from public.shifts a
     join public.shifts b
       on a.id < b.id
      and a.place_id = b.place_id
      and a.start_at < b.end_at
      and b.start_at < a.end_at
    where a.place_id = '30000000-0000-0000-0000-000000000001'
      and a.start_at < now() + interval '4 hours'
      and b.start_at < now() + interval '4 hours'
      and a.end_at > now() - interval '4 hours'
      and b.end_at > now() - interval '4 hours'),
  0,
  'night edit does not overlap the preserved in-progress shift'
);

set local role authenticated;
select throws_ok(
  $$insert into public.place_slots (place_id, position, start_time, start_day_offset, duration_minutes)
    values ('30000000-0000-0000-0000-000000000001', 1, '04:00:00', 0, 60)$$,
  'Place slots must not overlap on the same night',
  'SRS-3.1 overlapping place slots are rejected');

update public.memberships set fixed_slot_id = '60000000-0000-0000-0000-000000000001', rotation_order = null
 where id = '50000000-0000-0000-0000-000000000001';
delete from public.place_slots where id = '60000000-0000-0000-0000-000000000001';
reset role;
select is(
  (select fixed_slot_id is null and rotation_order is not null
   from public.memberships where id = '50000000-0000-0000-0000-000000000001'),
  true,
  'deleting a fixed slot promotes fixed guards to rotating with a valid rotation_order');

-- coordinator reorders slots atomically and another place coordinator is rejected
insert into public.place_slots (id, place_id, position, start_time, start_day_offset, duration_minutes) values
  ('60000000-0000-0000-0000-000000000011', '30000000-0000-0000-0000-000000000001', 0, '18:00:00', 0, 180),
  ('60000000-0000-0000-0000-000000000012', '30000000-0000-0000-0000-000000000001', 1, '21:00:00', 0, 180);

select set_config('request.jwt.claims', '{"sub":"20000000-0000-0000-0000-000000000004","role":"authenticated"}', true);
set local role authenticated;
select throws_ok(
  $$select public.reorder_place_slots('30000000-0000-0000-0000-000000000001', array['60000000-0000-0000-0000-000000000012','60000000-0000-0000-0000-000000000011']::uuid[])$$,
  '42501',
  'Not allowed',
  'coordinator of another place cannot call reorder_place_slots');
reset role;

select set_config('request.jwt.claims', '{"sub":"20000000-0000-0000-0000-000000000002","role":"authenticated"}', true);
set local role authenticated;
select public.reorder_place_slots(
  '30000000-0000-0000-0000-000000000001',
  array['60000000-0000-0000-0000-000000000012','60000000-0000-0000-0000-000000000011']::uuid[]
);
reset role;
select is(
  (select string_agg(id::text, ',' order by position) from public.place_slots where place_id = '30000000-0000-0000-0000-000000000001'),
  '60000000-0000-0000-0000-000000000012,60000000-0000-0000-0000-000000000011',
  'reorder_place_slots swaps positions atomically');

-- replacing default slots retains assignments for slots that keep their IDs
update public.memberships
   set fixed_slot_id = '60000000-0000-0000-0000-000000000011',
       rotation_order = null
 where id = '50000000-0000-0000-0000-000000000001';

select set_config('request.jwt.claims', '{"sub":"20000000-0000-0000-0000-000000000004","role":"authenticated"}', true);
set local role authenticated;
select throws_ok(
  $$select public.replace_place_slots(
      '30000000-0000-0000-0000-000000000001',
      '[{"id":"60000000-0000-0000-0000-000000000011","start_time":"18:00","start_day_offset":0,"duration_minutes":180}]'::jsonb
    )$$,
  '42501',
  'Not allowed',
  'coordinator of another place cannot replace default slots');
reset role;

select set_config('request.jwt.claims', '{"sub":"20000000-0000-0000-0000-000000000002","role":"authenticated"}', true);
set local role authenticated;
select throws_ok(
  $$select public.replace_place_slots('30000000-0000-0000-0000-000000000001', '[]'::jsonb)$$,
  '22023',
  'At least one slot is required',
  'replace_place_slots rejects an empty default schedule');
select public.replace_place_slots(
  '30000000-0000-0000-0000-000000000001',
  jsonb_build_array(
    jsonb_build_object(
      'id', '60000000-0000-0000-0000-000000000011',
      'start_time', '18:30',
      'start_day_offset', 0,
      'duration_minutes', 180
    ),
    jsonb_build_object(
      'id', '60000000-0000-0000-0000-000000000012',
      'start_time', '21:30',
      'start_day_offset', 0,
      'duration_minutes', 120
    )
  )
);
reset role;
select is(
  (select string_agg(id::text, ',' order by position)
     from public.place_slots
    where place_id = '30000000-0000-0000-0000-000000000001'),
  '60000000-0000-0000-0000-000000000011,60000000-0000-0000-0000-000000000012',
  'replace_place_slots retains slot IDs and applies the requested order');
select is(
  (select fixed_slot_id::text
     from public.memberships
    where id = '50000000-0000-0000-0000-000000000001'),
  '60000000-0000-0000-0000-000000000011',
  'replace_place_slots preserves fixed-guard assignments for retained slots');
select is(
  (select slot_id::text
     from public.shifts
    where id = '40000000-0000-0000-0000-000000000010'),
  '60000000-0000-0000-0000-000000000011',
  'replace_place_slots preserves shift-to-slot references for retained slots');

set local role authenticated;
select public.replace_place_slots(
  '30000000-0000-0000-0000-000000000001',
  jsonb_build_array(jsonb_build_object(
    'id', '60000000-0000-0000-0000-000000000012',
    'start_time', '21:30',
    'start_day_offset', 0,
    'duration_minutes', 120
  ))
);
reset role;
select is(
  (select fixed_slot_id is null and rotation_order is not null
     from public.memberships
    where id = '50000000-0000-0000-0000-000000000001'),
  true,
  'removing a fixed slot promotes its guards to rotation');
select is(
  (select slot_id is null
     from public.shifts
    where id = '40000000-0000-0000-0000-000000000010'),
  true,
  'removing a slot clears the references of its shifts');

-- replace_generated_shifts replaces an unstarted future generated shift whose start moved past p_to
insert into public.shifts (id, place_id, slot_id, start_at, end_at, source) values
  ('40000000-0000-0000-0000-000000000010', '30000000-0000-0000-0000-000000000001', '60000000-0000-0000-0000-000000000011', now() + interval '10 days', now() + interval '10 days 3 hours', 'generated');

set local role authenticated;
select public.replace_generated_shifts(
  '30000000-0000-0000-0000-000000000001',
  now(),
  now() + interval '5 days',
  jsonb_build_array(jsonb_build_object(
    'slot_id', '60000000-0000-0000-0000-000000000011',
    'start_at', now() + interval '4 days',
    'end_at', now() + interval '4 days 3 hours',
    'guard_ids', '[]'::jsonb
  ))
);
reset role;
select is(
  (select start_at <= now() + interval '5 days' from public.shifts where slot_id = '60000000-0000-0000-0000-000000000011' and start_at >= now() + interval '3 days' limit 1),
  true,
  'replace_generated_shifts replaces stale unstarted generated shift even when time moved across window');

-- users first_name/last_name and consistent lowercase DB normalization
insert into public.users (id, first_name, last_name, name, phone, has_smartphone) values
  ('10000000-0000-0000-0000-000000000099', '  ADANE ', '  KeBeDe  ', '', '0911999999', false);
select is(
  (select first_name || '|' || last_name || '|' || name from public.users where id = '10000000-0000-0000-0000-000000000099'),
  'adane|kebede|adane kebede',
  'USR-1 users trigger normalizes first_name, last_name, and name to lowercase');

insert into public.places (id, name) values
  ('30000000-0000-0000-0000-000000000099', '  NORTH   Gate ');
select is(
  (select name from public.places where id = '30000000-0000-0000-0000-000000000099'),
  'north gate',
  'PLC-1 places trigger normalizes place name to lowercase');

select * from finish();
rollback;

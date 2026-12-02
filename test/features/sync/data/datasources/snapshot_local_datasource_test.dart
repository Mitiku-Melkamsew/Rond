import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rond/core/data/app_database.dart';
import 'package:rond/features/alarms/data/datasources/alarm_settings_local_datasource.dart';
import 'package:rond/features/alarms/data/repositories/alarm_settings_repository_impl.dart';
import 'package:rond/features/alarms/domain/entities/alarm_settings_data.dart';
import 'package:rond/features/alarms/domain/entities/offline_alarm_override.dart';
import 'package:rond/features/announcements/data/datasources/announcements_local_datasource.dart';
import 'package:rond/features/announcements/data/datasources/announcements_remote_datasource.dart';
import 'package:rond/features/announcements/data/repositories/announcements_repository_impl.dart';
import 'package:rond/features/members/data/datasources/members_local_datasource.dart';
import 'package:rond/features/members/data/datasources/members_remote_datasource.dart';
import 'package:rond/features/members/data/repositories/members_repository_impl.dart';
import 'package:rond/features/places/data/datasources/places_local_datasource.dart';
import 'package:rond/features/places/data/datasources/places_remote_datasource.dart';
import 'package:rond/features/places/data/repositories/places_repository_impl.dart';
import 'package:rond/features/schedule/data/datasources/schedule_local_datasource.dart';
import 'package:rond/features/schedule/data/datasources/schedule_remote_datasource.dart';
import 'package:rond/features/schedule/data/repositories/schedule_repository_impl.dart';
import 'package:rond/features/schedule/domain/entities/shift.dart';
import 'package:rond/features/settings/data/datasources/settings_local_datasource.dart';
import 'package:rond/features/settings/data/datasources/settings_remote_datasource.dart';
import 'package:rond/features/settings/data/repositories/settings_repository_impl.dart';
import 'package:rond/features/sync/data/datasources/snapshot_local_datasource.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _MockSupabase extends Mock implements SupabaseClient {}

void main() {
  late AppDatabase db;
  late _MockSupabase client;
  String? capturedZone;
  late DriftSnapshotLocalDataSource local;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    client = _MockSupabase();
    capturedZone = null;
    local = DriftSnapshotLocalDataSource(
      db,
      onTimeZone: (z) => capturedZone = z,
    );
  });

  tearDown(() => db.close());

  Map<String, dynamic> fixture({
    String placeName = 'North Gate',
    String timeZone = 'Africa/Nairobi',
    bool includeShift = true,
  }) => {
    'synced_at': '2026-11-25T06:00:00Z',
    'current_user_id': 'u1',
    'app_settings': {'time_zone': timeZone},
    'users': [
      {
        'id': 'u1',
        'first_name': 'daniel',
        'last_name': 'abebe',
        'name': 'daniel abebe',
        'phone': '0911000001',
        'is_general_admin': false,
        'has_smartphone': true,
        'is_active': true,
      },
    ],
    'places': [
      {'id': 'p1', 'name': placeName},
    ],
    'place_slots': [
      {
        'id': 'sl1',
        'place_id': 'p1',
        'position': 0,
        'start_time': '05:00:00',
        'start_day_offset': 1,
        'duration_minutes': 120,
      },
    ],
    'memberships': [
      {
        'id': 'm1',
        'place_id': 'p1',
        'user_id': 'u1',
        'is_coordinator': true,
        'is_guard': true,
        'rotation_order': 0,
        'fixed_slot_id': null,
      },
    ],
    'shifts': [
      if (includeShift)
        {
          'id': 'sh1',
          'place_id': 'p1',
          'slot_id': 'sl1',
          'start_at': '2026-11-26T02:00:00Z',
          'end_at': '2026-11-26T04:00:00Z',
          'source': 'manual',
        },
    ],
    'shift_guards': [
      if (includeShift) {'shift_id': 'sh1', 'user_id': 'u1'},
    ],
    'announcements': [
      {
        'id': 'a1',
        'place_id': null,
        'title': 'Notice',
        'body': 'Bring torch',
        'created_at': '2026-11-25T05:00:00Z',
      },
    ],
  };

  PlacesRepositoryImpl placesRepo() => PlacesRepositoryImpl(
    DriftPlacesLocalDataSource(db),
    SupabasePlacesRemoteDataSource(client),
  );

  MembersRepositoryImpl membersRepo() => MembersRepositoryImpl(
    DriftMembersLocalDataSource(db),
    SupabaseMembersRemoteDataSource(client),
  );

  ScheduleRepositoryImpl scheduleRepo() => ScheduleRepositoryImpl(
    DriftScheduleLocalDataSource(db),
    SupabaseScheduleRemoteDataSource(client),
  );

  test(
    'SYN-1, A-1 replaces snapshot atomically, propagates timezone, and streams entities from Drift',
    () async {
      final syncedAt = await local.replaceFromJson(
        fixture(timeZone: 'Africa/Addis_Ababa'),
      );
      expect(syncedAt, DateTime.utc(2026, 11, 25, 6));
      expect(capturedZone, 'Africa/Addis_Ababa');

      final places = await placesRepo().watchPlaces().first;
      final slots = await placesRepo().watchSlots('p1').first;
      final allSlots = await placesRepo().watchAllSlots().first;
      final users = await membersRepo().watchUsers().first;
      final memberships = await membersRepo().watchMemberships().first;
      final shifts = await scheduleRepo().watchShifts().first;
      final news = await AnnouncementsRepositoryImpl(
        DriftAnnouncementsLocalDataSource(db),
        SupabaseAnnouncementsRemoteDataSource(client),
      ).watchAnnouncements().first;
      final tz = await SettingsRepositoryImpl(
        DriftSettingsLocalDataSource(db),
        SupabaseSettingsRemoteDataSource(client),
      ).watchTimeZone().first;

      expect(places.single.name, 'North Gate');
      expect(places.single.displayName, 'North Gate');
      expect(slots.single.durationMinutes, 120);
      expect(allSlots, slots);
      expect(users.single.firstName, 'daniel');
      expect(users.single.lastName, 'abebe');
      expect(users.single.displayName, 'Daniel Abebe');
      expect(const AlarmSettingsData().leadMinutes, 10);
      expect(
        (await AlarmSettingsRepositoryImpl(
          DriftAlarmSettingsLocalDataSource(db),
        ).watch().first).leadMinutes,
        10,
      );
      expect(memberships.single.isCoordinator, isTrue);
      expect(shifts.single.source, ShiftSource.manual);
      expect(shifts.single.guardIds, ['u1']);
      expect(news.single.title, 'Notice');
      expect(tz, 'Africa/Addis_Ababa');

      await local.replaceFromJson(
        fixture(placeName: 'Market', includeShift: false),
      );
      expect((await placesRepo().watchPlaces().first).single.name, 'Market');
      expect(await scheduleRepo().watchShifts().first, isEmpty);
    },
  );

  test(
    'SYN-3, AUTH-6 preserves snapshot on failed parse and preserves local alarm settings on logout',
    () async {
      await local.replaceFromJson(fixture());
      final alarmRepo = AlarmSettingsRepositoryImpl(
        DriftAlarmSettingsLocalDataSource(db),
      );
      await alarmRepo.save(
        const AlarmSettingsData(
          enabled: false,
          leadMinutes: 45,
          disabledShiftIds: {'sh1'},
        ),
      );

      await expectLater(
        () => local.replaceFromJson({
          'synced_at': '2026-11-25T07:00:00Z',
          'users': [
            {'id': 123},
          ],
        }),
        throwsA(anything),
      );
      expect(
        (await placesRepo().watchPlaces().first).single.name,
        'North Gate',
      );

      await db.clearSnapshot();
      expect(await placesRepo().watchPlaces().first, isEmpty);
      final alarms = await alarmRepo.watch().first;
      expect(alarms.enabled, isFalse);
      expect(alarms.leadMinutes, 45);
      expect(alarms.disabledShiftIds, {'sh1'});

      // Offline alarm overrides with clearOnSync == true are purged on next snapshot sync;
      // persistent overrides (clearOnSync == false) remain.
      await alarmRepo.saveOverride(
        OfflineAlarmOverride(
          id: 'ov-temp',
          placeName: 'Temp Gate',
          start: DateTime.utc(2026, 11, 26, 18),
          clearOnSync: true,
        ),
      );
      await alarmRepo.saveOverride(
        OfflineAlarmOverride(
          id: 'ov-keep',
          placeName: 'Keep Gate',
          start: DateTime.utc(2026, 11, 27, 18),
          clearOnSync: false,
        ),
      );
      await local.replaceFromJson(fixture());
      final afterSync = await alarmRepo.watchOverrides().first;
      expect(afterSync.map((o) => o.id), ['ov-keep']);
      await alarmRepo.deleteOverride('ov-keep');
      expect(await alarmRepo.watchOverrides().first, isEmpty);
    },
  );
}

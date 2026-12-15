import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rond/core/time/community_time.dart';
import 'package:rond/features/alarms/domain/entities/alarm_settings_data.dart';
import 'package:rond/features/alarms/domain/repositories/alarm_settings_repository.dart';
import 'package:rond/features/auth/domain/repositories/auth_repository.dart';
import 'package:rond/features/auth/domain/entities/current_user.dart';
import 'package:rond/features/members/domain/entities/app_user.dart';
import 'package:rond/features/members/domain/repositories/members_repository.dart';
import 'package:rond/features/places/domain/entities/place.dart';
import 'package:rond/features/places/domain/repositories/places_repository.dart';
import 'package:rond/features/places/domain/usecases/watch_guard_home.dart';
import 'package:rond/features/schedule/domain/entities/time_range.dart';
import 'package:rond/features/schedule/domain/entities/night_view.dart';
import 'package:rond/features/schedule/domain/repositories/schedule_repository.dart';
import 'package:rond/features/schedule/domain/entities/shift.dart';
import 'package:timezone/data/latest.dart' as tzdata;

import '../../../../helpers/fake_clock.dart';

class _MockAuth extends Mock implements AuthRepository {}

class _MockSchedule extends Mock implements ScheduleRepository {}

class _MockPlaces extends Mock implements PlacesRepository {}

class _MockMembers extends Mock implements MembersRepository {}

class _MockSettings extends Mock implements AlarmSettingsRepository {}

void main() {
  setUpAll(tzdata.initializeTimeZones);

  test(
    'DUT-1, MYS-1 WatchGuardHome returns upcoming shifts, companions (including dormant), and other places with same shift today only',
    () async {
      final auth = _MockAuth();
      final schedule = _MockSchedule();
      final places = _MockPlaces();
      final members = _MockMembers();
      final settings = _MockSettings();
      final time = TimezoneCommunityTime('Africa/Nairobi');
      // 2026-11-25 18:00 UTC = 9:00 PM EAT on watch night 2026-11-25
      final clock = FakeClock(DateTime.utc(2026, 11, 25, 18, 0));

      const me = CurrentUser(
        id: 'u1',
        firstName: 'adane',
        lastName: 'kebede',
        name: 'adane kebede',
        phone: '0911000001',
        isGeneralAdmin: false,
        coordinatorPlaceIds: {},
      );
      const u1 = AppUser(
        id: 'u1',
        firstName: 'adane',
        lastName: 'kebede',
        name: 'adane kebede',
        phone: '0911000001',
        isGeneralAdmin: false,
        hasSmartphone: true,
        isActive: true,
      );
      const comp = AppUser(
        id: 'u2',
        firstName: 'mulugeta',
        lastName: 'abebe',
        name: 'mulugeta abebe',
        phone: '0911000002',
        isGeneralAdmin: false,
        hasSmartphone: true,
        isActive: false, // dormant/unavailable
      );
      const otherGuardToday = AppUser(
        id: 'u3',
        firstName: 'frew',
        lastName: 'tadesse',
        name: 'frew tadesse',
        phone: '0911000003',
        isGeneralAdmin: false,
        hasSmartphone: true,
        isActive: true,
      );
      const otherGuardTomorrow = AppUser(
        id: 'u4',
        firstName: 'bahiru',
        lastName: 'bekele',
        name: 'bahiru bekele',
        phone: '0911000004',
        isGeneralAdmin: false,
        hasSmartphone: true,
        isActive: true,
      );

      final north = Place(id: 'p1', name: 'north gate');
      final market = Place(id: 'p2', name: 'market');
      final east = Place(id: 'p3', name: 'east gate');

      // Tonight 10:00 PM - 12:00 AM EAT (19:00 - 21:00 UTC)
      final tonightStart = DateTime.utc(2026, 11, 25, 19);
      final tonightEnd = DateTime.utc(2026, 11, 25, 21);
      final tomorrowStart = DateTime.utc(2026, 11, 26, 19);
      final tomorrowEnd = DateTime.utc(2026, 11, 26, 21);

      final shifts = [
        Shift(
          id: 'my-tonight',
          placeId: 'p1',
          start: tonightStart,
          end: tonightEnd,
          source: ShiftSource.generated,
          guardIds: const ['u1', 'u2'],
        ),
        // Overlapping shift at Market on the same night
        Shift(
          id: 'market-tonight',
          placeId: 'p2',
          start: tonightStart,
          end: tonightEnd,
          source: ShiftSource.generated,
          guardIds: const ['u3'],
        ),
        // Different slot at East Gate later the same night (does NOT match my shift time)
        Shift(
          id: 'east-later-tonight',
          placeId: 'p3',
          start: DateTime.utc(2026, 11, 25, 21),
          end: DateTime.utc(2026, 11, 25, 23),
          source: ShiftSource.generated,
          guardIds: const ['u4'],
        ),
        // Tomorrow's shift at Market must NOT appear in "other places same shift today"
        Shift(
          id: 'market-tomorrow',
          placeId: 'p2',
          start: tomorrowStart,
          end: tomorrowEnd,
          source: ShiftSource.generated,
          guardIds: const ['u4'],
        ),
        Shift(
          id: 'my-tomorrow',
          placeId: 'p1',
          start: tomorrowStart,
          end: tomorrowEnd,
          source: ShiftSource.generated,
          guardIds: const ['u1'],
        ),
      ];

      when(() => auth.watchCurrentUser()).thenAnswer((_) => Stream.value(me));
      when(
        () => schedule.watchShifts(),
      ).thenAnswer((_) => Stream.value(shifts));
      when(
        () => places.watchPlaces(),
      ).thenAnswer((_) => Stream.value([north, market, east]));
      when(
        () => places.watchAllSlots(),
      ).thenAnswer((_) => Stream.value(const []));
      when(() => members.watchUsers()).thenAnswer(
        (_) =>
            Stream.value(const [u1, comp, otherGuardToday, otherGuardTomorrow]),
      );
      when(
        () => members.watchMemberships(),
      ).thenAnswer((_) => Stream.value(const []));
      when(
        () => settings.watch(),
      ).thenAnswer((_) => Stream.value(const AlarmSettingsData()));

      final home = await WatchGuardHome(
        auth,
        schedule,
        places,
        members,
        settings,
        NightViewBuilder(const CoverageChecker(), time),
        clock,
      )().first;

      expect(home.todayShift?.shift.id, 'my-tonight');
      expect(home.todayShift?.placeName, 'North Gate');
      expect(home.todayCompanions.map((u) => u.id), ['u2']);
      expect(home.todayCompanions.single.isActive, isFalse);
      expect(home.otherPlacesSameShiftToday, hasLength(1));
      expect(home.otherPlacesSameShiftToday.single.placeName, 'Market');
      expect(home.otherPlacesSameShiftToday.single.guards.map((g) => g.id), [
        'u3',
      ]);
      expect(home.upcomingShifts.map((s) => s.shift.id), [
        'my-tonight',
        'my-tomorrow',
      ]);

      when(() => auth.watchCurrentUser()).thenAnswer((_) => Stream.value(null));
      final empty = await WatchGuardHome(
        auth,
        schedule,
        places,
        members,
        settings,
        NightViewBuilder(const CoverageChecker(), time),
        clock,
      )().first;
      expect(empty.todayShift, isNull);
      expect(empty.upcomingShifts, isEmpty);
    },
  );

  test('DUT-1 hero falls back to the next upcoming watch', () async {
    final auth = _MockAuth();
    final schedule = _MockSchedule();
    final places = _MockPlaces();
    final members = _MockMembers();
    final settings = _MockSettings();
    final time = TimezoneCommunityTime('Africa/Nairobi');
    // 06:00 UTC = 9:00 AM EAT; the active night is the one that began yesterday.
    final clock = FakeClock(DateTime.utc(2026, 11, 25, 6, 0));

    const me = CurrentUser(
      id: 'u1',
      firstName: 'adane',
      lastName: 'kebede',
      name: 'adane kebede',
      phone: '0911000001',
      isGeneralAdmin: false,
      coordinatorPlaceIds: {},
    );
    const u1 = AppUser(
      id: 'u1',
      firstName: 'adane',
      lastName: 'kebede',
      name: 'adane kebede',
      phone: '0911000001',
      isGeneralAdmin: false,
      hasSmartphone: true,
      isActive: true,
    );
    final north = Place(id: 'p1', name: 'north gate');
    final shifts = [
      Shift(
        id: 'my-later',
        placeId: 'p1',
        start: DateTime.utc(2026, 11, 25, 19),
        end: DateTime.utc(2026, 11, 25, 21),
        source: ShiftSource.generated,
        guardIds: const ['u1'],
      ),
    ];

    when(() => auth.watchCurrentUser()).thenAnswer((_) => Stream.value(me));
    when(() => schedule.watchShifts()).thenAnswer((_) => Stream.value(shifts));
    when(() => places.watchPlaces()).thenAnswer((_) => Stream.value([north]));
    when(
      () => places.watchAllSlots(),
    ).thenAnswer((_) => Stream.value(const []));
    when(
      () => members.watchUsers(),
    ).thenAnswer((_) => Stream.value(const [u1]));
    when(
      () => members.watchMemberships(),
    ).thenAnswer((_) => Stream.value(const []));
    when(
      () => settings.watch(),
    ).thenAnswer((_) => Stream.value(const AlarmSettingsData()));

    final home = await WatchGuardHome(
      auth,
      schedule,
      places,
      members,
      settings,
      NightViewBuilder(const CoverageChecker(), time),
      clock,
    )().first;

    expect(home.todayShift?.shift.id, 'my-later');
    expect(home.otherPlacesSameShiftToday, isEmpty);
  });

  test(
    'DUT-1 nextShift targets the relieving shift after my shift, not an earlier shift tonight',
    () async {
      final auth = _MockAuth();
      final schedule = _MockSchedule();
      final places = _MockPlaces();
      final members = _MockMembers();
      final settings = _MockSettings();
      final time = TimezoneCommunityTime('Africa/Nairobi');
      final clock = FakeClock(DateTime.utc(2026, 11, 25, 17, 0));

      const me = CurrentUser(
        id: 'u1',
        firstName: 'adane',
        lastName: 'kebede',
        name: 'adane kebede',
        phone: '0911000001',
        isGeneralAdmin: false,
        coordinatorPlaceIds: {},
      );
      const u1 = AppUser(
        id: 'u1',
        firstName: 'adane',
        lastName: 'kebede',
        name: 'adane kebede',
        phone: '0911000001',
        isGeneralAdmin: false,
        hasSmartphone: true,
        isActive: true,
      );
      const u2 = AppUser(
        id: 'u2',
        firstName: 'earlier',
        lastName: 'guard',
        name: 'earlier guard',
        phone: '0911000002',
        isGeneralAdmin: false,
        hasSmartphone: true,
        isActive: true,
      );
      const u3 = AppUser(
        id: 'u3',
        firstName: 'relief',
        lastName: 'guard',
        name: 'relief guard',
        phone: '0911000003',
        isGeneralAdmin: false,
        hasSmartphone: true,
        isActive: true,
      );
      const north = Place(id: 'p1', name: 'north gate');
      final shifts = [
        Shift(
          id: 'early',
          placeId: 'p1',
          start: DateTime.utc(2026, 11, 25, 18),
          end: DateTime.utc(2026, 11, 25, 20),
          source: ShiftSource.generated,
          guardIds: const ['u2'],
        ),
        Shift(
          id: 'mine',
          placeId: 'p1',
          start: DateTime.utc(2026, 11, 25, 20),
          end: DateTime.utc(2026, 11, 25, 22),
          source: ShiftSource.generated,
          guardIds: const ['u1'],
        ),
        Shift(
          id: 'relief',
          placeId: 'p1',
          start: DateTime.utc(2026, 11, 25, 22),
          end: DateTime.utc(2026, 11, 26, 0),
          source: ShiftSource.generated,
          guardIds: const ['u3'],
        ),
      ];

      when(() => auth.watchCurrentUser()).thenAnswer((_) => Stream.value(me));
      when(
        () => schedule.watchShifts(),
      ).thenAnswer((_) => Stream.value(shifts));
      when(() => places.watchPlaces()).thenAnswer((_) => Stream.value([north]));
      when(
        () => places.watchAllSlots(),
      ).thenAnswer((_) => Stream.value(const []));
      when(
        () => members.watchUsers(),
      ).thenAnswer((_) => Stream.value(const [u1, u2, u3]));
      when(
        () => members.watchMemberships(),
      ).thenAnswer((_) => Stream.value(const []));
      when(
        () => settings.watch(),
      ).thenAnswer((_) => Stream.value(const AlarmSettingsData()));

      final home = await WatchGuardHome(
        auth,
        schedule,
        places,
        members,
        settings,
        NightViewBuilder(const CoverageChecker(), time),
        clock,
      )().first;

      expect(home.todayShift?.shift.id, 'mine');
      expect(home.nextShift?.id, 'relief');
      expect(home.nextGuards.map((g) => g.id), ['u3']);
      expect(home.isLastShiftTonight, isFalse);
    },
  );
}

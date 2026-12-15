import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rond/core/time/community_time.dart';
import 'package:rond/features/members/domain/entities/app_user.dart';
import 'package:rond/features/members/domain/entities/membership.dart';
import 'package:rond/features/members/domain/repositories/members_repository.dart';
import 'package:rond/features/places/domain/entities/place.dart';
import 'package:rond/features/places/domain/entities/slot.dart';
import 'package:rond/features/places/domain/repositories/places_repository.dart';
import 'package:rond/features/places/domain/usecases/watch_manage_place_summary.dart';
import 'package:rond/features/schedule/domain/entities/night_view.dart';
import 'package:rond/features/schedule/domain/entities/shift.dart';
import 'package:rond/features/schedule/domain/entities/time_range.dart';
import 'package:rond/features/schedule/domain/repositories/schedule_repository.dart';
import 'package:timezone/data/latest.dart' as tzdata;

import '../../../../helpers/fake_clock.dart';

class _MockPlaces extends Mock implements PlacesRepository {}

class _MockMembers extends Mock implements MembersRepository {}

class _MockSchedule extends Mock implements ScheduleRepository {}

void main() {
  setUpAll(tzdata.initializeTimeZones);

  test(
    'PLC-1 WatchManagePlaceSummary returns null when missing and aggregates summary counts cleanly',
    () async {
      final places = _MockPlaces();
      final members = _MockMembers();
      final schedule = _MockSchedule();
      final time = TimezoneCommunityTime('Africa/Nairobi');
      final clock = FakeClock(DateTime.utc(2026, 11, 26, 7)); // 10 AM EAT

      final place = Place(id: 'p1', name: 'Market');
      const s1 = Slot(
        id: 's1',
        placeId: 'p1',
        position: 1,
        startTime: Duration(hours: 21),
        startDayOffset: 0,
        durationMinutes: 180,
      );
      const s0 = Slot(
        id: 's0',
        placeId: 'p1',
        position: 0,
        startTime: Duration(hours: 18),
        startDayOffset: 0,
        durationMinutes: 180,
      );
      const u1 = AppUser(
        id: 'u1',
        firstName: 'adane',
        lastName: 'kebede',
        name: 'adane kebede',
        phone: '1',
        isGeneralAdmin: false,
        hasSmartphone: true,
        isActive: true,
      );
      const u2 = AppUser(
        id: 'u2',
        firstName: 'dan',
        lastName: 'tadesse',
        name: 'dan tadesse',
        phone: '2',
        isGeneralAdmin: false,
        hasSmartphone: true,
        isActive: true,
      );

      final uc = WatchManagePlaceSummary(
        places,
        members,
        schedule,
        NightViewBuilder(const CoverageChecker(), time),
        clock,
      );

      when(
        () => places.watchPlaces(),
      ).thenAnswer((_) => Stream.value(const []));
      when(
        () => places.watchSlots('missing'),
      ).thenAnswer((_) => Stream.value(const []));
      when(
        () => members.watchUsers(),
      ).thenAnswer((_) => Stream.value(const []));
      when(
        () => members.watchMemberships(),
      ).thenAnswer((_) => Stream.value(const []));
      when(
        () => schedule.watchShifts(),
      ).thenAnswer((_) => Stream.value(const []));
      expect(await uc('missing').first, isNull);

      final night = DateTime.utc(2026, 11, 26);
      when(() => places.watchPlaces()).thenAnswer((_) => Stream.value([place]));
      when(
        () => places.watchSlots('p1'),
      ).thenAnswer((_) => Stream.value(const [s1, s0]));
      when(
        () => members.watchUsers(),
      ).thenAnswer((_) => Stream.value(const [u1, u2]));
      when(() => members.watchMemberships()).thenAnswer(
        (_) => Stream.value(const [
          Membership(
            id: 'm1',
            placeId: 'p1',
            userId: 'u1',
            isCoordinator: false,
            isGuard: true,
          ),
          Membership(
            id: 'm2',
            placeId: 'p1',
            userId: 'u2',
            isCoordinator: true,
            isGuard: false,
          ),
        ]),
      );
      when(() => schedule.watchShifts()).thenAnswer(
        (_) => Stream.value([
          Shift(
            id: 'sh1',
            placeId: 'p1',
            slotId: 's0',
            start: time.instantFor(
              nightDate: night,
              timeOfDay: const Duration(hours: 18),
              dayOffset: 0,
            ),
            end: time.instantFor(
              nightDate: night,
              timeOfDay: const Duration(hours: 21),
              dayOffset: 0,
            ),
            source: ShiftSource.generated,
            guardIds: const ['u1'],
          ),
        ]),
      );

      final expectedGapStart = time.instantFor(
        nightDate: night,
        timeOfDay: const Duration(hours: 21),
        dayOffset: 0,
      );
      final expectedGapEnd = expectedGapStart.add(const Duration(minutes: 180));
      final summary = (await uc('p1').first)!;
      expect(summary.slots.map((s) => s.id), ['s0', 's1']);
      expect(summary.guardCount, 1);
      expect(summary.coordinators, ['Dan Tadesse']);
      expect(summary.generatedAny, isTrue);
      expect(summary.uncoveredCount, 1);
      expect(summary.firstGapNight, night);
      expect(
        summary.firstGapRange,
        TimeRange(expectedGapStart, expectedGapEnd),
      );
      expect(summary.props, [
        place,
        summary.slots,
        1,
        const ['Dan Tadesse'],
        true,
        1,
        night,
        TimeRange(expectedGapStart, expectedGapEnd),
      ]);
    },
  );
}

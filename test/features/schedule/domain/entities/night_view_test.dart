import 'package:flutter_test/flutter_test.dart';
import 'package:rond/core/time/community_time.dart';
import 'package:rond/features/members/domain/entities/app_user.dart';
import 'package:rond/features/places/domain/entities/slot.dart';
import 'package:rond/features/schedule/domain/entities/time_range.dart';
import 'package:rond/features/schedule/domain/entities/night_view.dart';
import 'package:rond/features/schedule/domain/entities/shift.dart';
import 'package:timezone/data/latest.dart' as tzdata;

void main() {
  setUpAll(tzdata.initializeTimeZones);

  test(
    'SHF-1 / SHF-7 NightViewBuilder assigns shifts by noon boundary and reports night gaps',
    () {
      final time = TimezoneCommunityTime('Africa/Nairobi');
      final builder = NightViewBuilder(const CoverageChecker(), time);

      // 2026-11-26 05:00 AM EAT (= 02:00 UTC) belongs to night 2026-11-25.
      expect(
        builder.nightOf(DateTime.utc(2026, 11, 26, 2, 0)),
        DateTime.utc(2026, 11, 25),
      );
      // 2026-11-26 12:00 PM EAT (= 09:00 UTC) begins night 2026-11-26.
      expect(
        builder.nightOf(DateTime.utc(2026, 11, 26, 9, 0)),
        DateTime.utc(2026, 11, 26),
      );

      final slots = [
        const Slot(
          id: 's0',
          placeId: 'p1',
          position: 0,
          startTime: Duration(hours: 3),
          startDayOffset: 1,
          durationMinutes: 120,
        ),
        const Slot(
          id: 's1',
          placeId: 'p1',
          position: 1,
          startTime: Duration(hours: 5),
          startDayOffset: 1,
          durationMinutes: 120,
        ),
      ];
      final users = [
        const AppUser(
          id: 'u1',
          name: 'Daniel',
          phone: '0911',
          isGeneralAdmin: false,
          hasSmartphone: true,
          isActive: true,
        ),
      ];
      final shifts = [
        Shift(
          id: 'sh1',
          placeId: 'p1',
          slotId: 's0',
          nightDate: DateTime.utc(2026, 11, 25),
          start: time.instantFor(
            nightDate: DateTime.utc(2026, 11, 25),
            timeOfDay: const Duration(hours: 3),
            dayOffset: 1,
          ),
          end: time.instantFor(
            nightDate: DateTime.utc(2026, 11, 25),
            timeOfDay: const Duration(hours: 5),
            dayOffset: 1,
          ),
          source: ShiftSource.generated,
          guardIds: const ['u1'],
        ),
      ];

      final view = builder.build(
        night: DateTime.utc(2026, 11, 25),
        slots: slots,
        shifts: shifts,
        users: users,
      );
      expect(view.shifts, hasLength(1));
      expect(view.shifts.first.guards, users);
      expect(view.uncovered, [
        TimeRange(
          time.instantFor(
            nightDate: DateTime.utc(2026, 11, 25),
            timeOfDay: const Duration(hours: 5),
            dayOffset: 1,
          ),
          time.instantFor(
            nightDate: DateTime.utc(2026, 11, 25),
            timeOfDay: const Duration(hours: 7),
            dayOffset: 1,
          ),
        ),
      ]);
    },
  );

  test(
    'SHF-7 NightViewBuilder ignores scheduled breaks between non-contiguous slots and computes activeOrUpcomingNight',
    () {
      final time = TimezoneCommunityTime('Africa/Nairobi');
      final builder = NightViewBuilder(const CoverageChecker(), time);
      final night = DateTime.utc(2026, 11, 25);

      // 6:00 PM - 9:00 PM, scheduled 1h break 9:00 PM - 10:00 PM, then 10:00 PM - 6:00 AM.
      const sEvening = Slot(
        id: 's0',
        placeId: 'p1',
        position: 0,
        startTime: Duration(hours: 18),
        startDayOffset: 0,
        durationMinutes: 180,
      );
      const sLate = Slot(
        id: 's1',
        placeId: 'p1',
        position: 1,
        startTime: Duration(hours: 22),
        startDayOffset: 0,
        durationMinutes: 480,
      );
      const u1 = AppUser(
        id: 'u1',
        name: 'Adane',
        phone: '1',
        isGeneralAdmin: false,
        hasSmartphone: true,
        isActive: true,
      );
      const u2 = AppUser(
        id: 'u2',
        name: 'Bahiru',
        phone: '2',
        isGeneralAdmin: false,
        hasSmartphone: true,
        isActive: true,
      );

      final covered = [
        Shift(
          id: 'sh0',
          placeId: 'p1',
          slotId: 's0',
          nightDate: night,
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
        Shift(
          id: 'sh1',
          placeId: 'p1',
          slotId: 's1',
          nightDate: night,
          start: time.instantFor(
            nightDate: night,
            timeOfDay: const Duration(hours: 22),
            dayOffset: 0,
          ),
          end: time.instantFor(
            nightDate: night,
            timeOfDay: const Duration(hours: 6),
            dayOffset: 1,
          ),
          source: ShiftSource.generated,
          guardIds: const ['u2'],
        ),
      ];

      final okView = builder.build(
        night: night,
        slots: const [sEvening, sLate],
        shifts: covered,
        users: const [u1, u2],
      );
      expect(okView.uncovered, isEmpty);

      // Shortening the second shift to 5:00 AM still warns about 5:00 AM - 6:00 AM, not the break.
      final shortened = [
        covered[0],
        Shift(
          id: 'sh1',
          placeId: 'p1',
          slotId: 's1',
          nightDate: night,
          start: covered[1].start,
          end: time.instantFor(
            nightDate: night,
            timeOfDay: const Duration(hours: 5),
            dayOffset: 1,
          ),
          source: ShiftSource.manual,
          guardIds: const ['u2'],
        ),
      ];
      final gapView = builder.build(
        night: night,
        slots: const [sEvening, sLate],
        shifts: shortened,
        users: const [u1, u2],
      );
      expect(gapView.uncovered, [
        TimeRange(
          time.instantFor(
            nightDate: night,
            timeOfDay: const Duration(hours: 5),
            dayOffset: 1,
          ),
          time.instantFor(
            nightDate: night,
            timeOfDay: const Duration(hours: 6),
            dayOffset: 1,
          ),
        ),
      ]);

      // At 10:00 AM EAT on Nov 26 (after Nov 25's 6 PM - 6 AM finished), activeOrUpcomingNight moves to Nov 26!
      expect(
        builder.activeOrUpcomingNight(DateTime.utc(2026, 11, 26, 7, 0), const [
          sEvening,
          sLate,
        ]),
        DateTime.utc(2026, 11, 26),
      );

      // At 4:00 AM EAT on Nov 26 (still inside Nov 25's watch ending 6 AM), stays Nov 25.
      expect(
        builder.activeOrUpcomingNight(DateTime.utc(2026, 11, 26, 1, 0), const [
          sEvening,
          sLate,
        ]),
        DateTime.utc(2026, 11, 25),
      );
    },
  );
}

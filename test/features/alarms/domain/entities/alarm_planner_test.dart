import 'package:flutter_test/flutter_test.dart';
import 'package:rond/features/alarms/domain/entities/alarm_planner.dart';
import 'package:rond/features/alarms/domain/entities/planned_alarm.dart';
import 'package:rond/features/schedule/domain/entities/shift.dart';

void main() {
  const planner = AlarmPlanner();
  final now = DateTime.utc(2026, 11, 25, 12);

  Shift shift(String id, Duration offset, List<String> guards) => Shift(
    id: id,
    placeId: 'p1',
    start: now.add(offset),
    end: now.add(offset + const Duration(hours: 2)),
    source: ShiftSource.generated,
    guardIds: guards,
  );

  group('AlarmPlanner', () {
    test(
      'ALM-1, ALM-4, ALM-5 schedules alarms within 7-day horizon honoring lead time and disabled shifts',
      () {
        final shifts = [
          shift('tooSoon', const Duration(minutes: 20), [
            'me',
          ]), // alarm at -10m < now
          shift('tomorrow', const Duration(days: 1), ['me']),
          shift('disabled', const Duration(days: 2), ['me']),
          shift('other', const Duration(days: 3), ['someoneElse']),
          shift('afterHorizon', const Duration(days: 8), ['me']),
        ];

        final planned = planner.plan(
          userId: 'me',
          shifts: shifts,
          now: now,
          lead: const Duration(minutes: 30),
          horizon: const Duration(days: 7),
          disabledShiftIds: const {'disabled'},
          describe: (s) => 'Market · ${s.id}',
        );

        expect(planned, [
          PlannedAlarm(
            shiftId: 'tomorrow',
            at: now
                .add(const Duration(days: 1))
                .subtract(const Duration(minutes: 30)),
            title: 'Shift starts soon',
            body: 'Market · tomorrow',
          ),
        ]);
      },
    );

    test('ALM-6 returns empty alarms for basic-phone guards', () {
      final planned = planner.plan(
        userId: 'me',
        shifts: [
          shift('tomorrow', const Duration(days: 1), ['me']),
        ],
        now: now,
        lead: const Duration(minutes: 30),
        horizon: const Duration(days: 7),
        disabledShiftIds: const {},
        describe: (_) => 'Market',
        hasSmartphone: false,
      );
      expect(planned, isEmpty);
    });
  });
}

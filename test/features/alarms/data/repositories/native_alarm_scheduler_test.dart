import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rond/features/alarms/data/datasources/native_alarm_datasource.dart';
import 'package:rond/features/alarms/data/repositories/native_alarm_scheduler.dart';
import 'package:rond/features/alarms/domain/entities/planned_alarm.dart';

import '../../../../helpers/fake_clock.dart';

class _MockNativeAlarmApi extends Mock implements NativeAlarmApi {}

void main() {
  test(
    'ALM-2, ALM-3 NativeAlarmScheduler cancels all, skips past alarms, and schedules future alarms natively',
    () async {
      final api = _MockNativeAlarmApi();
      final now = DateTime.utc(2026, 11, 25, 12, 0);
      final clock = FakeClock(now);
      when(() => api.cancelAll()).thenAnswer((_) async {});
      when(() => api.scheduleAll(any())).thenAnswer((_) async {});

      final scheduler = NativeAlarmScheduler(api, clock: clock);
      await scheduler.cancelAll();
      verify(() => api.cancelAll()).called(1);

      // Empty or past-only schedules skip channel call.
      await scheduler.scheduleAll([
        PlannedAlarm(
          shiftId: 'past',
          at: now.subtract(const Duration(minutes: 1)),
          title: 'Old',
          body: 'Should skip',
        ),
      ]);
      verifyNever(() => api.scheduleAll(any()));

      final futureAt = now.add(const Duration(minutes: 30));
      await scheduler.scheduleAll([
        PlannedAlarm(
          shiftId: 'past',
          at: now.subtract(const Duration(minutes: 1)),
          title: 'Old',
          body: 'Should skip',
        ),
        PlannedAlarm(
          shiftId: 'future-1',
          at: futureAt,
          title: 'Shift starts soon',
          body: 'Market · 6:00 PM',
        ),
      ]);

      final id = NativeAlarmScheduler.notificationIdFor('future-1');
      expect(id, greaterThan(0));
      verify(
        () => api.scheduleAll([
          {
            'id': id,
            'shiftId': 'future-1',
            'triggerAtMillis': futureAt.toUtc().millisecondsSinceEpoch,
            'title': 'Shift starts soon',
            'body': 'Market · 6:00 PM',
          },
        ]),
      ).called(1);
    },
  );
}

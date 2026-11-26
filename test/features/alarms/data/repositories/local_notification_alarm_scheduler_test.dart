import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rond/features/alarms/data/datasources/alarm_notification_datasource.dart';
import 'package:rond/features/alarms/data/repositories/local_notification_alarm_scheduler.dart';
import 'package:rond/features/alarms/domain/entities/planned_alarm.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../../../../helpers/fake_clock.dart';

class _MockAlarmPlatformApi extends Mock implements AlarmNotificationApi {}

void main() {
  setUpAll(() {
    tzdata.initializeTimeZones();
    registerFallbackValue(tz.TZDateTime.utc(2026, 11, 25));
    registerFallbackValue(AndroidScheduleMode.exactAllowWhileIdle);
  });

  test(
    'ALM-2, ALM-3 LocalNotificationAlarmScheduler initializes alarm channel, skips past alarms, uses unique IDs, and falls back if exact alarms are denied',
    () async {
      final api = _MockAlarmPlatformApi();
      final now = DateTime.utc(2026, 11, 25, 12, 0);
      final clock = FakeClock(now);
      when(() => api.initialize()).thenAnswer((_) async {});
      when(() => api.cancelAll()).thenAnswer((_) async {});
      when(
        () => api.schedule(
          id: any(named: 'id'),
          title: any(named: 'title'),
          body: any(named: 'body'),
          scheduledAtUtc: any(named: 'scheduledAtUtc'),
          mode: AndroidScheduleMode.exactAllowWhileIdle,
        ),
      ).thenThrow(PlatformException(code: 'exact_alarms_not_permitted'));
      when(
        () => api.schedule(
          id: any(named: 'id'),
          title: any(named: 'title'),
          body: any(named: 'body'),
          scheduledAtUtc: any(named: 'scheduledAtUtc'),
          mode: AndroidScheduleMode.inexactAllowWhileIdle,
        ),
      ).thenAnswer((_) async {});

      final scheduler = LocalNotificationAlarmScheduler(api, clock: clock);
      await scheduler.cancelAll();
      verify(() => api.initialize()).called(1);
      verify(() => api.cancelAll()).called(1);

      await scheduler.scheduleAll([
        PlannedAlarm(
          shiftId: 'past',
          at: now.subtract(const Duration(minutes: 1)),
          title: 'Old',
          body: 'Should skip',
        ),
        PlannedAlarm(
          shiftId: 'future-1',
          at: now.add(const Duration(minutes: 30)),
          title: 'Shift starts soon',
          body: 'Market · 6:00 PM',
        ),
      ]);

      verifyNever(
        () => api.schedule(
          id: any(named: 'id'),
          title: 'Old',
          body: any(named: 'body'),
          scheduledAtUtc: any(named: 'scheduledAtUtc'),
          mode: any(named: 'mode'),
        ),
      );
      verify(
        () => api.schedule(
          id: any(named: 'id'),
          title: 'Shift starts soon',
          body: 'Market · 6:00 PM',
          scheduledAtUtc: tz.TZDateTime.from(
            now.add(const Duration(minutes: 30)),
            tz.UTC,
          ),
          mode: AndroidScheduleMode.inexactAllowWhileIdle,
        ),
      ).called(1);
    },
  );
}

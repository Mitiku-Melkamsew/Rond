import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../../../core/clock/clock.dart';
import '../../domain/entities/planned_alarm.dart';
import '../../domain/repositories/alarm_scheduler.dart';
import '../datasources/alarm_notification_datasource.dart';

/// Real local alarm scheduler backed by Android exact notifications / alarms (ALM-1..ALM-5).
class LocalNotificationAlarmScheduler implements AlarmScheduler {
  LocalNotificationAlarmScheduler(
    this._api, {
    Clock clock = const SystemClock(),
  }) : _clock = clock;

  final AlarmNotificationApi _api;
  final Clock _clock;

  /// Stable positive 31-bit notification ID across process restarts (FNV-1a).
  static int notificationIdFor(String key) {
    var hash = 0x811c9dc5;
    for (final code in key.codeUnits) {
      hash ^= code;
      hash = (hash * 0x01000193) & 0x7FFFFFFF;
    }
    return hash == 0 ? 1 : hash;
  }

  @override
  Future<void> cancelAll() async {
    await _api.initialize();
    await _api.cancelAll();
  }

  @override
  Future<void> scheduleAll(List<PlannedAlarm> alarms) async {
    await _api.initialize();
    final now = _clock.now();
    for (final alarm in alarms) {
      if (!alarm.at.isAfter(now)) continue;
      final id = notificationIdFor(alarm.shiftId);
      final when = tz.TZDateTime.from(alarm.at.toUtc(), tz.UTC);
      try {
        await _api.schedule(
          id: id,
          title: alarm.title,
          body: alarm.body,
          scheduledAtUtc: when,
          mode: AndroidScheduleMode.exactAllowWhileIdle,
        );
      } on PlatformException catch (e) {
        if (e.code != 'exact_alarms_not_permitted') rethrow;
        await _api.schedule(
          id: id,
          title: alarm.title,
          body: alarm.body,
          scheduledAtUtc: when,
          mode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }
    }
  }
}

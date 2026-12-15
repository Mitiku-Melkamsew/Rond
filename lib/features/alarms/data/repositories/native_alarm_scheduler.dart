import '../../../../core/clock/clock.dart';
import '../../domain/entities/planned_alarm.dart';
import '../../domain/repositories/alarm_scheduler.dart';
import '../../domain/repositories/native_alarm_api.dart';

/// Local alarm scheduler backed by native Android AlarmClock + ForegroundService (ALM-1..ALM-5).
class NativeAlarmScheduler implements AlarmScheduler {
  NativeAlarmScheduler(this._api, {Clock clock = const SystemClock()})
    : _clock = clock;

  final NativeAlarmApi _api;
  final Clock _clock;

  /// Stable non-zero 31-bit alarm ID across process restarts and reboots (FNV-1a).
  static int notificationIdFor(String key) {
    var hash = 0x811c9dc5;
    for (final code in key.codeUnits) {
      hash ^= code;
      hash = (hash * 0x01000193) & 0x7FFFFFFF;
    }
    return hash == 0 ? 1 : hash;
  }

  @override
  Future<void> cancelAll() => _api.cancelAll();

  @override
  Future<void> syncPreferences({
    required int snoozeMinutes,
    required String ringtoneKey,
    String? ringtoneUri,
  }) => _api.setAlarmPreferences(
    snoozeMinutes: snoozeMinutes,
    ringtoneKey: ringtoneKey,
    ringtoneUri: ringtoneUri,
  );

  @override
  Future<void> scheduleAll(List<PlannedAlarm> alarms) async {
    final now = _clock.now();
    final entries = <Map<String, Object>>[
      for (final alarm in alarms)
        if (alarm.at.isAfter(now))
          {
            'id': notificationIdFor(alarm.shiftId),
            'shiftId': alarm.shiftId,
            'triggerAtMillis': alarm.at.toUtc().millisecondsSinceEpoch,
            'title': alarm.title,
            'body': alarm.body,
          },
    ];
    if (entries.isEmpty) return;
    await _api.scheduleAll(entries);
  }
}

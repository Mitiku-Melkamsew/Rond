import '../entities/planned_alarm.dart';

abstract interface class AlarmScheduler {
  Future<void> scheduleAll(List<PlannedAlarm> alarms);
  Future<void> cancelAll();
  Future<void> syncPreferences({
    required int snoozeMinutes,
    required String ringtoneKey,
    String? ringtoneUri,
  }) async {}
}

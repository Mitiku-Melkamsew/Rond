import '../entities/planned_alarm.dart';

abstract interface class AlarmScheduler {
  Future<void> scheduleAll(List<PlannedAlarm> alarms);
  Future<void> cancelAll();
}

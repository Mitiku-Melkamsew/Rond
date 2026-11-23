import '../domain/alarm_scheduler.dart';

/// Placeholder until the alarm spike picks a real implementation (see ARCHITECTURE section 2).
class NoopAlarmScheduler implements AlarmScheduler {
  @override
  Future<void> scheduleAll(List<PlannedAlarm> alarms) async {}

  @override
  Future<void> cancelAll() async {}
}

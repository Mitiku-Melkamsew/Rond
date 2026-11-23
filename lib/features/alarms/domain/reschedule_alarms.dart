import 'alarm_scheduler.dart';

/// ALM-3: cancel everything and schedule again from the local snapshot. Run after every
/// successful sync and after device reboot.
/// TODO: read alarm settings + shifts, call AlarmPlanner, then AlarmScheduler.scheduleAll.
class RescheduleAlarms {
  RescheduleAlarms(this._scheduler);
  final AlarmScheduler _scheduler;

  Future<void> call() async {
    await _scheduler.cancelAll();
  }
}

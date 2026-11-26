import '../../../../core/clock/clock.dart';
import '../entities/planned_alarm.dart';
import '../repositories/alarm_scheduler.dart';

/// Sets a test alarm one minute from now so a guard can check that alarms really ring.
class ScheduleTestAlarm {
  ScheduleTestAlarm(this._scheduler, this._clock);
  final AlarmScheduler _scheduler;
  final Clock _clock;

  Future<void> call() => _scheduler.scheduleAll([
    PlannedAlarm(
      shiftId: 'test',
      at: _clock.now().add(const Duration(minutes: 1)),
      title: 'Test alarm',
      body: 'Rond alarms work on this phone.',
    ),
  ]);
}

import '../repositories/alarm_settings_repository.dart';
import 'reschedule_alarms.dart';

/// ALM-4: alarm on or off for one shift.
class ToggleShiftAlarm {
  ToggleShiftAlarm(this._repo, this._reschedule);
  final AlarmSettingsRepository _repo;
  final RescheduleAlarms _reschedule;

  Future<void> call(String shiftId, {required bool on}) async {
    final s = await _repo.watch().first;
    final ids = {...s.disabledShiftIds};
    on ? ids.remove(shiftId) : ids.add(shiftId);
    await _repo.save(s.copyWith(disabledShiftIds: ids));
    await _reschedule();
  }
}

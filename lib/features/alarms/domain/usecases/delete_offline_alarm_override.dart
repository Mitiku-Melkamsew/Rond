import '../repositories/alarm_settings_repository.dart';
import 'reschedule_alarms.dart';

class DeleteOfflineAlarmOverride {
  DeleteOfflineAlarmOverride(this._repo, this._reschedule);
  final AlarmSettingsRepository _repo;
  final RescheduleAlarms _reschedule;

  Future<void> call(String id) async {
    await _repo.deleteOverride(id);
    await _reschedule();
  }
}

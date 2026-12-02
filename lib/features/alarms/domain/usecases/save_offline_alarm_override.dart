import '../entities/offline_alarm_override.dart';
import '../repositories/alarm_settings_repository.dart';
import 'reschedule_alarms.dart';

class SaveOfflineAlarmOverride {
  SaveOfflineAlarmOverride(this._repo, this._reschedule);
  final AlarmSettingsRepository _repo;
  final RescheduleAlarms _reschedule;

  Future<void> call(OfflineAlarmOverride item) async {
    await _repo.saveOverride(item);
    await _reschedule();
  }
}

import '../entities/alarm_settings_data.dart';
import '../repositories/alarm_settings_repository.dart';
import 'reschedule_alarms.dart';

class SaveAlarmSettings {
  SaveAlarmSettings(this._repo, this._reschedule);
  final AlarmSettingsRepository _repo;
  final RescheduleAlarms _reschedule;

  Future<void> call(AlarmSettingsData data) async {
    await _repo.save(data);
    await _reschedule();
  }
}

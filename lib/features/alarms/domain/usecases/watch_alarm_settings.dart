import '../entities/alarm_settings_data.dart';
import '../repositories/alarm_settings_repository.dart';

class WatchAlarmSettings {
  WatchAlarmSettings(this._repo);
  final AlarmSettingsRepository _repo;

  Stream<AlarmSettingsData> call() => _repo.watch();
}

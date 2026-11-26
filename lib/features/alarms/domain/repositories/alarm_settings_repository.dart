import '../entities/alarm_settings_data.dart';

abstract interface class AlarmSettingsRepository {
  Stream<AlarmSettingsData> watch();
  Future<void> save(AlarmSettingsData data);
}

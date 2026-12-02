import '../entities/alarm_settings_data.dart';
import '../entities/offline_alarm_override.dart';

abstract interface class AlarmSettingsRepository {
  Stream<AlarmSettingsData> watch();
  Future<void> save(AlarmSettingsData data);
  Stream<List<OfflineAlarmOverride>> watchOverrides() => const Stream.empty();
  Future<void> saveOverride(OfflineAlarmOverride item) async {}
  Future<void> deleteOverride(String id) async {}
}

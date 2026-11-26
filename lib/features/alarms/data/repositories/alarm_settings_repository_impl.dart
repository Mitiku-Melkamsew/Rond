import '../../domain/entities/alarm_settings_data.dart';
import '../../domain/repositories/alarm_settings_repository.dart';
import '../datasources/alarm_settings_local_datasource.dart';

class AlarmSettingsRepositoryImpl implements AlarmSettingsRepository {
  AlarmSettingsRepositoryImpl(this._local);
  final AlarmSettingsLocalDataSource _local;

  @override
  Stream<AlarmSettingsData> watch() => _local.watch();

  @override
  Future<void> save(AlarmSettingsData data) => _local.save(data);
}

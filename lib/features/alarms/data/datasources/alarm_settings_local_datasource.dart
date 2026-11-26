import '../../../../core/data/app_database.dart';
import '../../domain/entities/alarm_settings_data.dart';
import '../models/alarm_settings_model.dart';

abstract interface class AlarmSettingsLocalDataSource {
  Stream<AlarmSettingsData> watch();
  Future<void> save(AlarmSettingsData data);
}

class DriftAlarmSettingsLocalDataSource
    implements AlarmSettingsLocalDataSource {
  DriftAlarmSettingsLocalDataSource(this._db);
  final AppDatabase _db;

  @override
  Stream<AlarmSettingsData> watch() => _db
      .select(_db.alarmSettings)
      .watchSingleOrNull()
      .map(AlarmSettingsModel.fromRow);

  @override
  Future<void> save(AlarmSettingsData data) => _db
      .into(_db.alarmSettings)
      .insertOnConflictUpdate(AlarmSettingsModel.toCompanion(data));
}

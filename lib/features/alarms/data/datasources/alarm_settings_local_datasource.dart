import 'package:drift/drift.dart';

import '../../../../core/data/app_database.dart';
import '../../domain/entities/alarm_settings_data.dart';
import '../../domain/entities/offline_alarm_override.dart';
import '../models/alarm_settings_model.dart';

abstract interface class AlarmSettingsLocalDataSource {
  Stream<AlarmSettingsData> watch();
  Future<void> save(AlarmSettingsData data);
  Stream<List<OfflineAlarmOverride>> watchOverrides();
  Future<void> saveOverride(OfflineAlarmOverride item);
  Future<void> deleteOverride(String id);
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

  @override
  Stream<List<OfflineAlarmOverride>> watchOverrides() =>
      (_db.select(
        _db.offlineAlarmOverrides,
      )..orderBy([(t) => OrderingTerm.asc(t.startAt)])).watch().map(
        (rows) => [for (final r in rows) OfflineAlarmOverrideModel.fromRow(r)],
      );

  @override
  Future<void> saveOverride(OfflineAlarmOverride item) => _db
      .into(_db.offlineAlarmOverrides)
      .insertOnConflictUpdate(OfflineAlarmOverrideModel.toCompanion(item));

  @override
  Future<void> deleteOverride(String id) => (_db.delete(
    _db.offlineAlarmOverrides,
  )..where((t) => t.id.equals(id))).go();
}

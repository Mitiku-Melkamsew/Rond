import '../../../../core/config/env.dart';
import '../../../../core/data/app_database.dart';

abstract interface class SettingsLocalDataSource {
  Stream<String> watchTimeZone();
}

class DriftSettingsLocalDataSource implements SettingsLocalDataSource {
  DriftSettingsLocalDataSource(this._db);
  final AppDatabase _db;

  @override
  Stream<String> watchTimeZone() => _db
      .select(_db.appSettingsTable)
      .watchSingleOrNull()
      .map((r) => r?.timeZone ?? Env.defaultTimeZone);
}

import '../../../../core/data/write_helpers.dart';
import '../../../../core/result/result.dart';
import '../../domain/repositories/settings_repository.dart';
import '../datasources/settings_local_datasource.dart';
import '../datasources/settings_remote_datasource.dart';

class SettingsRepositoryImpl implements SettingsRepository {
  SettingsRepositoryImpl(this._local, this._remote);
  final SettingsLocalDataSource _local;
  final SettingsRemoteDataSource _remote;

  @override
  Stream<String> watchTimeZone() => _local.watchTimeZone();

  @override
  Future<Result<void>> setTimeZone(String zoneName) =>
      guardedWrite(() => _remote.updateTimeZone(zoneName), expectRows: true);
}

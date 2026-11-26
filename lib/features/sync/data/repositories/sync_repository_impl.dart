import '../../../../core/data/error_mapper.dart';
import '../../../../core/result/result.dart';
import '../../domain/repositories/sync_repository.dart';
import '../datasources/snapshot_local_datasource.dart';
import '../datasources/snapshot_remote_datasource.dart';

class SyncRepositoryImpl implements SyncRepository {
  SyncRepositoryImpl(this._remote, this._local);
  final SnapshotRemoteDataSource _remote;
  final SnapshotLocalDataSource _local;

  Future<Result<DateTime>>? _inFlight;

  @override
  Future<Result<DateTime>> sync() =>
      _inFlight ??= _run().whenComplete(() => _inFlight = null);

  Future<Result<DateTime>> _run() async {
    try {
      final doc = await _remote.fetchSnapshot();
      final at = await _local.replaceFromJson(doc);
      return Ok(at);
    } catch (e) {
      return Err(mapError(e)); // old snapshot stays untouched (SYN-3)
    }
  }

  @override
  Stream<DateTime?> watchLastSynced() => _local.watchLastSynced();
}

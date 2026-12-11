import '../../../../core/data/error_mapper.dart';
import '../../../../core/result/result.dart';
import '../../../auth/data/datasources/auth_local_datasource.dart';
import '../../../auth/data/datasources/auth_remote_datasource.dart';
import '../../domain/entities/shift_change.dart';
import '../../domain/repositories/sync_repository.dart';
import '../datasources/snapshot_local_datasource.dart';
import '../datasources/snapshot_remote_datasource.dart';

class SyncRepositoryImpl implements SyncRepository {
  SyncRepositoryImpl(
    this._remote,
    this._local, {
    AuthRemoteDataSource? authRemote,
    AuthLocalDataSource? authLocal,
  }) : _authRemote = authRemote,
       _authLocal = authLocal;

  final SnapshotRemoteDataSource _remote;
  final SnapshotLocalDataSource _local;
  final AuthRemoteDataSource? _authRemote;
  final AuthLocalDataSource? _authLocal;

  Future<Result<DateTime>>? _inFlight;

  @override
  Future<Result<DateTime>> sync() =>
      _inFlight ??= _run().whenComplete(() => _inFlight = null);

  Future<void> _flushPendingAvailability() async {
    final authLocal = _authLocal;
    final authRemote = _authRemote;
    if (authLocal == null || authRemote == null) return;
    final pending = await authLocal.loadPendingAvailability();
    if (pending == null) return;
    await authRemote.setMyAvailability(
      until: pending.isUnavailable ? pending.untilDate : null,
      reason: pending.isUnavailable ? pending.reason : null,
    );
    await authLocal.clearPendingAvailability();
  }

  Future<Result<DateTime>> _run() async {
    try {
      await _flushPendingAvailability();
      final doc = await _remote.fetchSnapshot();
      final at = await _local.replaceFromJson(doc);
      return Ok(at);
    } catch (e) {
      return Err(mapError(e)); // old snapshot stays untouched (SYN-3)
    }
  }

  @override
  Stream<DateTime?> watchLastSynced() => _local.watchLastSynced();

  @override
  Stream<List<ShiftChange>> watchShiftChanges() => _local.watchShiftChanges();

  @override
  Future<void> markShiftChangesSeen({String? placeId, bool? forMe}) =>
      _local.markShiftChangesSeen(placeId: placeId, forMe: forMe);
}

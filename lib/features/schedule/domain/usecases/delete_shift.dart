import '../../../../core/result/result.dart';
import '../../../sync/domain/usecases/resync_after.dart';
import '../../../sync/domain/usecases/sync_snapshot.dart';
import '../repositories/schedule_repository.dart';

class DeleteShift {
  DeleteShift(this._repo, this._sync);

  final ScheduleRepository _repo;
  final SyncSnapshot _sync;

  Future<Result<void>> call(String shiftId) async =>
      resyncAfter(_sync, await _repo.deleteShift(shiftId));
}

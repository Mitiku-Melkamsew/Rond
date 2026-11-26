import '../../../../core/result/failure.dart';
import '../../../../core/result/result.dart';
import '../../../sync/domain/usecases/resync_after.dart';
import '../../../sync/domain/usecases/sync_snapshot.dart';
import '../repositories/schedule_repository.dart';

class SaveShift {
  SaveShift(this._repo, this._sync);

  final ScheduleRepository _repo;
  final SyncSnapshot _sync;

  Future<Result<void>> call({
    required String shiftId,
    required DateTime start,
    required DateTime end,
    required List<String> guardIds,
  }) async {
    if (!end.isAfter(start)) {
      return const Err<void>(ValidationFailure('End must be after start'));
    }
    return resyncAfter(
      _sync,
      await _repo.saveShift(
        shiftId: shiftId,
        start: start,
        end: end,
        guardIds: guardIds,
      ),
    );
  }
}

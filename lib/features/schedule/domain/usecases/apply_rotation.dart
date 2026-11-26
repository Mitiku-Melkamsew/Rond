import '../../../../core/result/result.dart';
import '../../../sync/domain/usecases/resync_after.dart';
import '../../../sync/domain/usecases/sync_snapshot.dart';
import '../entities/rotation_preview.dart';
import '../repositories/schedule_repository.dart';

class ApplyRotation {
  ApplyRotation(this._repo, this._sync);

  final ScheduleRepository _repo;
  final SyncSnapshot _sync;

  Future<Result<void>> call(String placeId, RotationPreview preview) async =>
      resyncAfter(
        _sync,
        await _repo.replaceGeneratedShifts(
          placeId: placeId,
          from: preview.from,
          to: preview.to,
          shifts: preview.shifts,
        ),
      );
}

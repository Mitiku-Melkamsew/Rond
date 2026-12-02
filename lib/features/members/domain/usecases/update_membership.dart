import '../../../../core/result/failure.dart';
import '../../../../core/result/result.dart';
import '../../../sync/domain/usecases/resync_after.dart';
import '../../../sync/domain/usecases/sync_snapshot.dart';
import '../entities/membership.dart';
import '../repositories/members_repository.dart';

class UpdateMembership {
  UpdateMembership(this._repo, this._sync);
  final MembersRepository _repo;
  final SyncSnapshot _sync;

  Future<Result<void>> call(Membership m) async {
    if (!m.isGuard && (m.rotationOrder != null || m.fixedSlotId != null)) {
      return const Err<void>(
        ValidationFailure(
          'Only guards can have a rotation order or fixed shift',
        ),
      );
    }
    if (m.fixedSlotId != null && m.rotationOrder != null) {
      return const Err<void>(
        ValidationFailure('A fixed guard cannot have a rotation order'),
      );
    }
    return resyncAfter(
      _sync,
      await _repo.updateMembership(
        id: m.id,
        isGuard: m.isGuard,
        isCoordinator: m.isCoordinator,
        rotationOrder: m.rotationOrder,
        fixedSlotId: m.fixedSlotId,
      ),
    );
  }
}

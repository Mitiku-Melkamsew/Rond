import '../../../../core/result/result.dart';
import '../../../sync/domain/usecases/resync_after.dart';
import '../../../sync/domain/usecases/sync_snapshot.dart';
import '../repositories/members_repository.dart';

/// AVL-3: coordinator or GA sets a member's availability and re-syncs.
class SetUserAvailability {
  SetUserAvailability(this._repo, this._sync);

  final MembersRepository _repo;
  final SyncSnapshot _sync;

  Future<Result<void>> call({
    required String userId,
    DateTime? until,
    String? reason,
  }) async => resyncAfter(
    _sync,
    await _repo.setUserAvailability(
      userId: userId,
      until: until,
      reason: reason,
    ),
  );
}

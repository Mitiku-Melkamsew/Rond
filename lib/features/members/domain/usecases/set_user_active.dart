import '../../../../core/result/result.dart';
import '../../../sync/domain/usecases/resync_after.dart';
import '../../../sync/domain/usecases/sync_snapshot.dart';
import '../repositories/members_repository.dart';

class SetUserActive {
  SetUserActive(this._repo, this._sync);
  final MembersRepository _repo;
  final SyncSnapshot _sync;

  Future<Result<void>> call({
    required String userId,
    required bool active,
  }) async => resyncAfter(
    _sync,
    await _repo.setUserActive(userId: userId, active: active),
  );
}

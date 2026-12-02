import '../../../../core/result/failure.dart';
import '../../../../core/result/result.dart';
import '../../../sync/domain/usecases/resync_after.dart';
import '../../../sync/domain/usecases/sync_snapshot.dart';
import '../repositories/members_repository.dart';

class AddMembers {
  AddMembers(this._repo, this._sync);
  final MembersRepository _repo;
  final SyncSnapshot _sync;

  Future<Result<void>> call({
    required String placeId,
    required List<String> userIds,
    required bool asGuard,
    required bool asCoordinator,
  }) async {
    if (userIds.isEmpty) {
      return const Err<void>(ValidationFailure('Select at least one user'));
    }
    final all = await _repo.watchMemberships().first;
    var next =
        all
            .where((m) => m.placeId == placeId && m.rotationOrder != null)
            .map((m) => m.rotationOrder!)
            .fold<int>(-1, (a, b) => a > b ? a : b) +
        1;
    for (final id in userIds) {
      final r = await _repo.addMember(
        placeId: placeId,
        userId: id,
        isGuard: asGuard,
        isCoordinator: asCoordinator,
        rotationOrder: asGuard ? next++ : null,
      );
      if (r is Err<void>) {
        // Sync partial writes so local UI matches committed members before failure.
        await _sync();
        return r;
      }
    }
    return resyncAfter(_sync, const Ok<void>(null));
  }
}

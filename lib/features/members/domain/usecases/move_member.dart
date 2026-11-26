import '../../../../core/result/result.dart';
import '../../../sync/domain/usecases/resync_after.dart';
import '../../../sync/domain/usecases/sync_snapshot.dart';
import '../repositories/members_repository.dart';

class MoveMember {
  MoveMember(this._repo, this._sync);
  final MembersRepository _repo;
  final SyncSnapshot _sync;

  /// [delta] -1 moves up, +1 moves down the rotation order.
  Future<Result<void>> call({
    required String placeId,
    required String membershipId,
    required int delta,
  }) async {
    final list =
        (await _repo.watchMemberships().first)
            .where(
              (m) =>
                  m.placeId == placeId &&
                  m.isGuard &&
                  m.fixedSlotId == null &&
                  m.rotationOrder != null,
            )
            .toList()
          ..sort((a, b) => a.rotationOrder!.compareTo(b.rotationOrder!));
    final i = list.indexWhere((m) => m.id == membershipId);
    final j = i + delta;
    if (i < 0 || j < 0 || j >= list.length) return const Ok<void>(null);
    return resyncAfter(_sync, await _repo.swapRotationOrder(list[i], list[j]));
  }
}

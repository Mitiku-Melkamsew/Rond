import '../../../../core/result/result.dart';
import '../../../sync/domain/usecases/resync_after.dart';
import '../../../sync/domain/usecases/sync_snapshot.dart';
import '../repositories/members_repository.dart';

class RemoveMember {
  RemoveMember(this._repo, this._sync);
  final MembersRepository _repo;
  final SyncSnapshot _sync;

  Future<Result<void>> call(String membershipId) async =>
      resyncAfter(_sync, await _repo.removeMember(membershipId));
}

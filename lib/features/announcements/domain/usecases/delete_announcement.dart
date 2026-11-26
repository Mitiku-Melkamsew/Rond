import '../../../../core/result/result.dart';
import '../../../sync/domain/usecases/resync_after.dart';
import '../../../sync/domain/usecases/sync_snapshot.dart';
import '../repositories/announcements_repository.dart';

class DeleteAnnouncement {
  DeleteAnnouncement(this._repo, this._sync);
  final AnnouncementsRepository _repo;
  final SyncSnapshot _sync;

  Future<Result<void>> call(String id) async =>
      resyncAfter(_sync, await _repo.delete(id));
}

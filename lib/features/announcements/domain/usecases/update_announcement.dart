import '../../../../core/result/result.dart';
import '../../../sync/domain/usecases/resync_after.dart';
import '../../../sync/domain/usecases/sync_snapshot.dart';
import '../repositories/announcements_repository.dart';
import 'announcement_validation.dart';

class UpdateAnnouncement {
  UpdateAnnouncement(this._repo, this._sync);
  final AnnouncementsRepository _repo;
  final SyncSnapshot _sync;

  Future<Result<void>> call({
    required String id,
    required String title,
    required String body,
  }) async {
    final bad = validateAnnouncementFields(title, body);
    if (bad != null) return Err<void>(bad);
    return resyncAfter(
      _sync,
      await _repo.update(id: id, title: title.trim(), body: body.trim()),
    );
  }
}

import '../../../../core/result/failure.dart';
import '../../../../core/result/result.dart';
import '../../../auth/domain/repositories/auth_repository.dart';
import '../../../sync/domain/usecases/resync_after.dart';
import '../../../sync/domain/usecases/sync_snapshot.dart';
import '../repositories/announcements_repository.dart';
import 'announcement_validation.dart';

/// ANN-1, ANN-2. [placeId] null posts to all places (general admin; enforced by server).
class PostAnnouncement {
  PostAnnouncement(this._repo, this._auth, this._sync);
  final AnnouncementsRepository _repo;
  final AuthRepository _auth;
  final SyncSnapshot _sync;

  Future<Result<void>> call({
    String? placeId,
    required String title,
    required String body,
  }) async {
    final bad = validateAnnouncementFields(title, body);
    if (bad != null) return Err<void>(bad);
    final me = await _auth.watchCurrentUser().first;
    if (me == null) return const Err<void>(UnauthorizedFailure());
    return resyncAfter(
      _sync,
      await _repo.create(
        placeId: placeId,
        title: title.trim(),
        body: body.trim(),
        createdBy: me.id,
      ),
    );
  }
}

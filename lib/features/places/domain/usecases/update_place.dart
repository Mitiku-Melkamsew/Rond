import '../../../../core/result/failure.dart';
import '../../../../core/result/result.dart';
import '../../../../core/text/name_casing.dart';
import '../../../sync/domain/usecases/resync_after.dart';
import '../../../sync/domain/usecases/sync_snapshot.dart';
import '../repositories/places_repository.dart';

class UpdatePlace {
  UpdatePlace(this._repo, this._sync);
  final PlacesRepository _repo;
  final SyncSnapshot _sync;

  Future<Result<void>> call({required String id, String? name}) async {
    if (name != null && name.trim().isEmpty) {
      return const Err<void>(ValidationFailure('Place name is required'));
    }
    return resyncAfter(
      _sync,
      await _repo.updatePlace(
        id: id,
        name: name == null ? null : NameCasing.normalizeForDb(name),
      ),
    );
  }
}

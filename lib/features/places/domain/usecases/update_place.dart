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

  Future<Result<void>> call({
    required String id,
    String? name,
    int? guardsPerSlot,
    DateTime? anchorDate,
  }) async {
    if (name != null && name.trim().isEmpty) {
      return const Err<void>(ValidationFailure('Place name is required'));
    }
    if (guardsPerSlot != null && guardsPerSlot < 1) {
      return const Err<void>(
        ValidationFailure('Guards per slot must be at least 1'),
      );
    }
    return resyncAfter(
      _sync,
      await _repo.updatePlace(
        id: id,
        name: name == null ? null : NameCasing.normalizeForDb(name),
        guardsPerSlot: guardsPerSlot,
        anchorDate: anchorDate,
      ),
    );
  }
}

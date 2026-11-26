import '../../../../core/result/result.dart';
import '../../../sync/domain/usecases/resync_after.dart';
import '../../../sync/domain/usecases/sync_snapshot.dart';
import '../repositories/places_repository.dart';

class ReorderSlots {
  ReorderSlots(this._repo, this._sync);
  final PlacesRepository _repo;
  final SyncSnapshot _sync;

  Future<Result<void>> call(String placeId, List<String> slotIds) async =>
      resyncAfter(_sync, await _repo.reorderSlots(placeId, slotIds));
}

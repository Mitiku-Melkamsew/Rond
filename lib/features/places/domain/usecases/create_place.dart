import '../../../../core/result/failure.dart';
import '../../../../core/result/result.dart';
import '../../../../core/text/name_casing.dart';
import '../../../sync/domain/usecases/resync_after.dart';
import '../../../sync/domain/usecases/sync_snapshot.dart';
import '../repositories/places_repository.dart';

class CreatePlace {
  CreatePlace(this._repo, this._sync);
  final PlacesRepository _repo;
  final SyncSnapshot _sync;

  /// Creates the place and its first slot, returning the created place ID (PLC-1).
  Future<Result<String>> call({
    required String name,
    required int guardsPerSlot,
    required Duration firstSlotStart,
    int firstSlotDayOffset = 0,
    required int firstSlotMinutes,
    required DateTime anchorDate,
  }) async {
    if (name.trim().isEmpty) {
      return const Err<String>(ValidationFailure('Place name is required'));
    }
    if (guardsPerSlot < 1) {
      return const Err<String>(
        ValidationFailure('Guards per slot must be at least 1'),
      );
    }
    if (firstSlotDayOffset != 0 && firstSlotDayOffset != 1) {
      return const Err<String>(
        ValidationFailure('Start day offset must be 0 or 1'),
      );
    }
    if (firstSlotMinutes < 1 || firstSlotMinutes > 1440) {
      return const Err<String>(
        ValidationFailure('Length must be between 1 minute and 24 hours'),
      );
    }
    final created = await _repo.createPlace(
      name: NameCasing.normalizeForDb(name),
      guardsPerSlot: guardsPerSlot,
      anchorDate: anchorDate,
    );
    if (created is Err<String>) return created;
    final placeId = (created as Ok<String>).value;
    final slot = await _repo.addSlot(
      placeId: placeId,
      position: 0,
      startTime: firstSlotStart,
      startDayOffset: firstSlotDayOffset,
      durationMinutes: firstSlotMinutes,
    );
    final res = await resyncAfter(_sync, slot);
    if (res is Err<void>) return Err<String>(res.failure);
    return Ok<String>(placeId);
  }
}

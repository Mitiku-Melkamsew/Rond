import '../../../../core/result/failure.dart';
import '../../../../core/result/result.dart';
import '../../../sync/domain/usecases/resync_after.dart';
import '../../../sync/domain/usecases/sync_snapshot.dart';
import '../entities/slot_draft.dart';
import '../repositories/places_repository.dart';
import 'slots_overlap.dart';

class ReplaceSlots {
  ReplaceSlots(this._repo, this._sync);

  final PlacesRepository _repo;
  final SyncSnapshot _sync;

  Future<Result<void>> call({
    required String placeId,
    required List<SlotDraft> slots,
  }) async {
    if (slots.isEmpty) {
      return const Err<void>(ValidationFailure('Add at least one shift'));
    }

    for (var i = 0; i < slots.length; i++) {
      final current = slots[i];
      if (current.startDayOffset != 0 && current.startDayOffset != 1) {
        return const Err<void>(
          ValidationFailure('Start day offset must be 0 or 1'),
        );
      }
      if (current.durationMinutes < 1 || current.durationMinutes > 1440) {
        return const Err<void>(
          ValidationFailure('Length must be between 1 minute and 24 hours'),
        );
      }
      for (final other in slots.skip(i + 1)) {
        if (slotsOverlap(
          aStart: current.startTime,
          aDayOffset: current.startDayOffset,
          aMinutes: current.durationMinutes,
          bStart: other.startTime,
          bDayOffset: other.startDayOffset,
          bMinutes: other.durationMinutes,
        )) {
          return const Err<void>(
            ValidationFailure(
              'Shifts of one place must not overlap on the same night',
            ),
          );
        }
      }
    }

    return resyncAfter(
      _sync,
      await _repo.replaceSlots(placeId: placeId, slots: slots),
    );
  }
}

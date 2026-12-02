import '../../../../core/result/failure.dart';
import '../../../../core/result/result.dart';
import '../../../sync/domain/usecases/resync_after.dart';
import '../../../sync/domain/usecases/sync_snapshot.dart';
import '../entities/slot.dart';
import '../repositories/places_repository.dart';
import 'slots_overlap.dart';

/// Adds a slot (existing == null, appended last) or edits an existing slot (PLC-2).
class SaveSlot {
  SaveSlot(this._repo, this._sync);
  final PlacesRepository _repo;
  final SyncSnapshot _sync;

  Future<Result<void>> call({
    required String placeId,
    Slot? existing,
    required Duration startTime,
    required int startDayOffset,
    required int durationMinutes,
  }) async {
    if (startDayOffset != 0 && startDayOffset != 1) {
      return const Err<void>(
        ValidationFailure('Start day offset must be 0 or 1'),
      );
    }
    if (durationMinutes < 1 || durationMinutes > 1440) {
      return const Err<void>(
        ValidationFailure('Length must be between 1 minute and 24 hours'),
      );
    }
    final slots = await _repo.watchSlots(placeId).first;
    for (final s in slots) {
      if (s.id == existing?.id) continue;
      if (slotsOverlap(
        aStart: startTime,
        aDayOffset: startDayOffset,
        aMinutes: durationMinutes,
        bStart: s.startTime,
        bDayOffset: s.startDayOffset,
        bMinutes: s.durationMinutes,
      )) {
        return const Err<void>(
          ValidationFailure(
            'Shifts of one place must not overlap on the same night',
          ),
        );
      }
    }
    if (existing != null) {
      return resyncAfter(
        _sync,
        await _repo.updateSlot(
          id: existing.id,
          startTime: startTime,
          startDayOffset: startDayOffset,
          durationMinutes: durationMinutes,
        ),
      );
    }
    final next = slots.isEmpty
        ? 0
        : slots.map((s) => s.position).reduce((a, b) => a > b ? a : b) + 1;
    return resyncAfter(
      _sync,
      await _repo.addSlot(
        placeId: placeId,
        position: next,
        startTime: startTime,
        startDayOffset: startDayOffset,
        durationMinutes: durationMinutes,
      ),
    );
  }
}

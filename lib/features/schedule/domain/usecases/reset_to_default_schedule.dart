import '../../../../core/result/result.dart';
import '../../../../core/time/community_time.dart';
import '../../../sync/domain/usecases/resync_after.dart';
import '../../../sync/domain/usecases/sync_snapshot.dart';
import '../entities/rotation_preview.dart';
import '../repositories/schedule_repository.dart';
import 'preview_rotation.dart';

/// Restores [placeId] from [fromNight] onward back to the untouched Default Blueprint.
class ResetToDefaultSchedule {
  ResetToDefaultSchedule(this._preview, this._schedule, this._sync, this._time);

  final PreviewRotation _preview;
  final ScheduleRepository _schedule;
  final SyncSnapshot _sync;
  final CommunityTime _time;

  Future<Result<void>> call({
    required String placeId,
    required DateTime fromNight,
    int nights = 30,
  }) async {
    final prev = await _preview(
      placeId,
      nights: nights,
      fromNightOverride: fromNight,
      ignoreExistingManual: true,
    );
    if (prev is Err<RotationPreview>) return Err<void>(prev.failure);
    final p = (prev as Ok<RotationPreview>).value;
    final nightNoon = _time.instantFor(
      nightDate: fromNight,
      timeOfDay: const Duration(hours: 12),
      dayOffset: 0,
    );
    return resyncAfter(
      _sync,
      await _schedule.replaceGeneratedShifts(
        placeId: placeId,
        from: nightNoon,
        to: p.to,
        shifts: p.shifts,
        overwriteManual: true,
      ),
    );
  }
}

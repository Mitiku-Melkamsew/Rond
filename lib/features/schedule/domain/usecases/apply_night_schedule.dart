import '../../../../core/result/failure.dart';
import '../../../../core/result/result.dart';
import '../../../../core/time/community_time.dart';
import '../../../sync/domain/usecases/resync_after.dart';
import '../../../sync/domain/usecases/sync_snapshot.dart';
import '../entities/night_rotation_planner.dart';
import '../repositories/schedule_repository.dart';

/// Saves edited shifts for [night] and optionally propagates that edited night forward.
class ApplyNightSchedule {
  ApplyNightSchedule(this._planner, this._schedule, this._sync, this._time);

  final NightRotationPlanner _planner;
  final ScheduleRepository _schedule;
  final SyncSnapshot _sync;
  final CommunityTime _time;

  Future<Result<void>> call({
    required String placeId,
    required DateTime night,
    required List<NightShiftDraft> drafts,
    required bool applyForward,
    int nights = 30,
  }) async {
    if (drafts.isEmpty) {
      return const Err<void>(
        ValidationFailure('Add at least one shift for this night'),
      );
    }
    for (final d in drafts) {
      if (d.durationMinutes < 1 || d.durationMinutes > 1440) {
        return const Err<void>(
          ValidationFailure('Shift length must be between 1 min and 24 hours'),
        );
      }
    }
    final generated = _planner.build(
      fromNight: night,
      drafts: drafts,
      applyForward: applyForward,
      nights: nights,
    );
    final from = _time.instantFor(
      nightDate: night,
      timeOfDay: const Duration(hours: 12),
      dayOffset: 0,
    );
    var to = _time.instantFor(
      nightDate: DateTime.utc(
        night.year,
        night.month,
        night.day + (applyForward ? nights : 1),
      ),
      timeOfDay: const Duration(hours: 12),
      dayOffset: 0,
    );
    for (final s in generated) {
      if (!s.start.isBefore(to)) to = s.start.add(const Duration(seconds: 1));
    }
    return resyncAfter(
      _sync,
      await _schedule.replaceGeneratedShifts(
        placeId: placeId,
        from: from,
        to: to,
        shifts: generated,
        overwriteManual: true,
      ),
    );
  }
}

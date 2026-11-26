import '../../../../core/clock/clock.dart';
import '../../../schedule/domain/repositories/schedule_repository.dart';

/// SHF-10: how many upcoming shifts a guard has (optionally only at one place).
class CountUpcomingShifts {
  CountUpcomingShifts(this._schedule, this._clock);
  final ScheduleRepository _schedule;
  final Clock _clock;

  Future<int> call(String userId, {String? placeId}) async {
    final now = _clock.now();
    final shifts = await _schedule.watchShifts().first;
    return shifts
        .where(
          (s) =>
              s.end.isAfter(now) &&
              s.guardIds.contains(userId) &&
              (placeId == null || s.placeId == placeId),
        )
        .length;
  }
}

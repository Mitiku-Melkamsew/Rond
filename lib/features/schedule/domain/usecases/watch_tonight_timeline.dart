import '../../../../core/clock/clock.dart';
import '../../../../core/util/combine_latest.dart';
import '../../../members/domain/entities/app_user.dart';
import '../../../members/domain/repositories/members_repository.dart';
import '../../../places/domain/entities/place.dart';
import '../../../places/domain/entities/slot.dart';
import '../../../places/domain/repositories/places_repository.dart';
import '../entities/night_view.dart';
import '../entities/shift.dart';
import '../entities/tonight_timeline_entry.dart';
import '../repositories/schedule_repository.dart';

/// Builds a chronological cross-place timeline for tonight's watch across
/// every place (active/upcoming shifts and coverage gaps).
class WatchTonightTimeline {
  WatchTonightTimeline(
    this._places,
    this._schedule,
    this._members,
    this._nightViewBuilder,
    this._clock,
  );

  final PlacesRepository _places;
  final ScheduleRepository _schedule;
  final MembersRepository _members;
  final NightViewBuilder _nightViewBuilder;
  final Clock _clock;

  Stream<List<TonightTimelineEntry>> call() =>
      combineLatest<List<TonightTimelineEntry>>(
        [
          _places.watchPlaces(),
          _places.watchAllSlots(),
          _schedule.watchShifts(),
          _members.watchUsers(),
          ticks(const Duration(minutes: 1)),
        ],
        (v) {
          final places = v[0] as List<Place>;
          final slots = v[1] as List<Slot>;
          final shifts = v[2] as List<Shift>;
          final users = v[3] as List<AppUser>;
          final now = _clock.now();

          final entries = <TonightTimelineEntry>[];
          for (final place in places) {
            final placeSlots = slots
                .where((s) => s.placeId == place.id)
                .toList()
              ..sort((a, b) => a.position.compareTo(b.position));
            final placeShifts = shifts
                .where((s) => s.placeId == place.id)
                .toList();
            final night = _nightViewBuilder.activeOrUpcomingNight(
              now,
              placeSlots,
            );
            final view = _nightViewBuilder.build(
              night: night,
              slots: placeSlots,
              shifts: placeShifts,
              users: users,
            );
            for (final sv in view.shifts) {
              final s = sv.shift;
              final isCurrent = !s.start.isAfter(now) && s.end.isAfter(now);
              entries.add(
                TonightTimelineEntry(
                  place: place,
                  night: night,
                  start: s.start,
                  end: s.end,
                  guards: sv.guards,
                  shiftId: s.id,
                  isManual: s.source == ShiftSource.manual,
                  isGap: sv.guards.isEmpty,
                  isCurrent: isCurrent,
                ),
              );
            }
            for (final gap in view.uncovered) {
              if (!gap.end.isAfter(now)) continue;
              final coveredByZeroGuardShift = view.shifts.any(
                (sv) =>
                    sv.guards.isEmpty &&
                    sv.shift.start == gap.start &&
                    sv.shift.end == gap.end,
              );
              if (coveredByZeroGuardShift) continue;
              entries.add(
                TonightTimelineEntry(
                  place: place,
                  night: night,
                  start: gap.start,
                  end: gap.end,
                  guards: const [],
                  isGap: true,
                  isCurrent: !gap.start.isAfter(now) && gap.end.isAfter(now),
                ),
              );
            }
          }

          entries.sort((a, b) {
            final t = a.start.compareTo(b.start);
            if (t != 0) return t;
            return a.place.displayName.compareTo(b.place.displayName);
          });
          return entries;
        },
      );
}

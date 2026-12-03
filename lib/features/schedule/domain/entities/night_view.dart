import 'package:equatable/equatable.dart';

import '../../../../core/time/community_time.dart';
import '../../../members/domain/entities/app_user.dart';
import '../../../places/domain/entities/slot.dart';
import 'horizon_summary.dart';
import 'shift.dart';
import 'time_range.dart';

class ShiftView extends Equatable {
  const ShiftView(this.shift, this.guards);

  final Shift shift;
  final List<AppUser> guards;

  @override
  List<Object?> get props => [shift, guards];
}

class NightView extends Equatable {
  const NightView({
    required this.night,
    required this.shifts,
    required this.uncovered,
  });

  final DateTime night;
  final List<ShiftView> shifts;
  final List<TimeRange> uncovered;

  @override
  List<Object?> get props => [night, shifts, uncovered];
}

/// Groups shifts into nights and finds uncovered time (SHF-1, SHF-7).
class NightViewBuilder {
  const NightViewBuilder(this._coverage, this._time);

  final CoverageChecker _coverage;
  final CommunityTime _time;

  /// The night (UTC date) an instant belongs to. Anything before noon belongs to the night
  /// that began the evening before.
  DateTime nightOf(DateTime instant) {
    final l = _time.toLocal(instant.subtract(const Duration(hours: 12)));
    return DateTime.utc(l.year, l.month, l.day);
  }

  /// Resolves the active or next upcoming night for a place given its [slots].
  DateTime activeOrUpcomingNight(DateTime now, List<Slot> slots) {
    final base = nightOf(now);
    if (slots.isEmpty) return base;
    DateTime? maxEnd;
    for (final s in slots) {
      final end = _time
          .instantFor(
            nightDate: base,
            timeOfDay: s.startTime,
            dayOffset: s.startDayOffset,
          )
          .add(Duration(minutes: s.durationMinutes));
      if (maxEnd == null || end.isAfter(maxEnd)) maxEnd = end;
    }
    if (maxEnd != null && !maxEnd.isAfter(now)) {
      return DateTime.utc(base.year, base.month, base.day + 1);
    }
    return base;
  }

  NightView build({
    required DateTime night,
    required List<Slot> slots,
    required List<Shift> shifts,
    required List<AppUser> users,
  }) {
    final byId = {for (final u in users) u.id: u};
    final inNight = shifts.where((s) {
      final n = nightOf(s.start);
      return n.year == night.year &&
          n.month == night.month &&
          n.day == night.day;
    }).toList()..sort((a, b) => a.start.compareTo(b.start));

    final slotIntervals = <TimeRange>[
      for (final s in slots)
        () {
          final begin = _time.instantFor(
            nightDate: night,
            timeOfDay: s.startTime,
            dayOffset: s.startDayOffset,
          );
          return TimeRange(
            begin,
            begin.add(Duration(minutes: s.durationMinutes)),
          );
        }(),
    ]..sort((a, b) => a.start.compareTo(b.start));

    final windows = <TimeRange>[];
    for (final r in slotIntervals) {
      if (windows.isEmpty || r.start.isAfter(windows.last.end)) {
        windows.add(r);
      } else if (r.end.isAfter(windows.last.end)) {
        windows[windows.length - 1] = TimeRange(windows.last.start, r.end);
      }
    }

    return NightView(
      night: night,
      shifts: [
        for (final s in inNight)
          ShiftView(s, [
            for (final id in s.guardIds)
              if (byId[id] != null) byId[id]!,
          ]),
      ],
      uncovered: _coverage.uncovered(inNight, windows),
    );
  }

  /// Summarizes generation status and future coverage gaps across the next
  /// [days] nights starting from [activeOrUpcomingNight].
  HorizonSummary summarizeHorizon({
    required DateTime now,
    required List<Slot> slots,
    required List<Shift> shifts,
    required List<AppUser> users,
    int days = 30,
  }) {
    if (slots.isEmpty) {
      return const HorizonSummary(generatedAny: false, uncoveredCount: 0);
    }
    final baseNight = activeOrUpcomingNight(now, slots);
    var generatedAny = false;
    var uncoveredCount = 0;
    DateTime? firstGapNight;
    TimeRange? firstGapRange;

    for (var i = 0; i < days; i++) {
      final night = DateTime.utc(
        baseNight.year,
        baseNight.month,
        baseNight.day + i,
      );
      final view = build(
        night: night,
        slots: slots,
        shifts: shifts,
        users: users,
      );
      if (view.shifts.isEmpty) continue;
      generatedAny = true;
      for (final gap in view.uncovered) {
        if (!gap.end.isAfter(now)) continue;
        uncoveredCount++;
        firstGapNight ??= night;
        firstGapRange ??= gap;
      }
    }

    return HorizonSummary(
      generatedAny: generatedAny,
      uncoveredCount: uncoveredCount,
      firstGapNight: firstGapNight,
      firstGapRange: firstGapRange,
    );
  }
}

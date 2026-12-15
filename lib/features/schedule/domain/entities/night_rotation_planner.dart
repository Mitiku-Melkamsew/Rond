import 'package:equatable/equatable.dart';

import '../../../../core/time/community_time.dart';
import '../../../places/domain/entities/slot.dart';
import 'overlap.dart';
import 'shift.dart';

const int _minutesPerDay = 1440;
const int _nightStartMinutes = 12 * 60; // 12:00, earliest editable boundary
const int _nightEndMinutes = 36 * 60; // 06:00 the next morning
const int _minShiftMinutes = 30;
const int _snapMinutes = 5;

/// Editable watch window for one shift in a night, independent of default [Slot]s.
class NightShiftDraft extends Equatable {
  const NightShiftDraft({
    this.slotId,
    required this.startTime,
    required this.startDayOffset,
    required this.durationMinutes,
    required this.guardIds,
  });

  final String? slotId;
  final Duration startTime;
  final int startDayOffset; // 0 = evening, 1 = after midnight
  final int durationMinutes;
  final List<String> guardIds;

  NightShiftDraft copyWith({
    String? Function()? slotId,
    Duration? startTime,
    int? startDayOffset,
    int? durationMinutes,
    List<String>? guardIds,
  }) => NightShiftDraft(
    slotId: slotId != null ? slotId() : this.slotId,
    startTime: startTime ?? this.startTime,
    startDayOffset: startDayOffset ?? this.startDayOffset,
    durationMinutes: durationMinutes ?? this.durationMinutes,
    guardIds: guardIds ?? this.guardIds,
  );

  @override
  List<Object?> get props => [
    slotId,
    startTime,
    startDayOffset,
    durationMinutes,
    guardIds,
  ];
}

/// Pure planner for editing one night (slots/durations, guards, order) and rotating forward.
class NightRotationPlanner {
  const NightRotationPlanner(
    this._time, [
    this._overlap = const OverlapChecker(),
  ]);

  final CommunityTime _time;
  final OverlapChecker _overlap;

  /// Converts an existing night's shifts (or default [slots] if empty) into editable drafts.
  List<NightShiftDraft> seedDrafts({
    required List<Shift> nightShifts,
    required List<Slot> slots,
  }) {
    if (nightShifts.isNotEmpty) {
      final sorted = [...nightShifts]
        ..sort((a, b) => a.start.compareTo(b.start));
      return [
        for (final s in sorted)
          () {
            final l = _time.toLocal(s.start);
            final mins = s.end
                .difference(s.start)
                .inMinutes
                .clamp(1, _minutesPerDay);
            return NightShiftDraft(
              slotId: s.slotId,
              startTime: Duration(hours: l.hour, minutes: l.minute),
              startDayOffset: l.hour < 12 ? 1 : 0,
              durationMinutes: mins,
              guardIds: List<String>.of(s.guardIds),
            );
          }(),
      ];
    }
    final sortedSlots = [...slots]
      ..sort((a, b) => a.position.compareTo(b.position));
    return [
      for (final slot in sortedSlots)
        NightShiftDraft(
          slotId: slot.id,
          startTime: slot.startTime,
          startDayOffset: slot.startDayOffset,
          durationMinutes: slot.durationMinutes,
          guardIds: const [],
        ),
    ];
  }

  /// Splits the last shift, appending its second half at the end.
  List<NightShiftDraft> appendShift(List<NightShiftDraft> current) {
    if (current.isEmpty || current.last.durationMinutes < 60) return current;

    final last = current.last;
    final lastStart =
        last.startDayOffset * _minutesPerDay + last.startTime.inMinutes;
    final retainedMinutes = (last.durationMinutes + 1) ~/ 2;
    final appendedMinutes = last.durationMinutes - retainedMinutes;
    final appendedStart = lastStart + retainedMinutes;
    final minuteOfDay = appendedStart % _minutesPerDay;
    final appended = NightShiftDraft(
      startTime: Duration(hours: minuteOfDay ~/ 60, minutes: minuteOfDay % 60),
      startDayOffset: appendedStart >= _minutesPerDay ? 1 : 0,
      durationMinutes: appendedMinutes,
      guardIds: const [],
    );

    return [
      ...current.take(current.length - 1),
      last.copyWith(slotId: () => null, durationMinutes: retainedMinutes),
      appended,
    ];
  }

  /// Removes a shift and extends its previous neighbor, or the next one if first.
  List<NightShiftDraft> removeShift(List<NightShiftDraft> current, int index) {
    if (current.length <= 1 || index < 0 || index >= current.length) {
      return current;
    }

    final next = [...current];
    final removed = next.removeAt(index);
    final neighborIndex = index == 0 ? 0 : index - 1;
    final neighbor = next[neighborIndex];
    if (index == 0) {
      final start =
          neighbor.startDayOffset * _minutesPerDay +
          neighbor.startTime.inMinutes -
          removed.durationMinutes;
      final minuteOfDay = start % _minutesPerDay;
      next[neighborIndex] = neighbor.copyWith(
        slotId: () => null,
        startTime: Duration(
          hours: minuteOfDay ~/ 60,
          minutes: minuteOfDay % 60,
        ),
        startDayOffset: start >= _minutesPerDay ? 1 : 0,
        durationMinutes: neighbor.durationMinutes + removed.durationMinutes,
      );
    } else {
      next[neighborIndex] = neighbor.copyWith(
        slotId: () => null,
        durationMinutes: neighbor.durationMinutes + removed.durationMinutes,
      );
    }
    return next;
  }

  /// Moves one boundary of the night timeline, keeping every shift contiguous.
  ///
  /// [boundary] is 0 for the night start, `drafts.length` for the night end,
  /// and the start of shift `boundary` in between. [newMinutes] is minutes
  /// from the evening the night starts (720 = 12:00, 1080 = 18:00,
  /// 1440 = after midnight). The result never has gaps or overlaps and keeps
  /// every shift at least 30 minutes long.
  List<NightShiftDraft> moveBoundary({
    required List<NightShiftDraft> current,
    required int boundary,
    required int newMinutes,
  }) {
    if (current.isEmpty || boundary < 0 || boundary > current.length) {
      return current;
    }
    final bounds = <int>[
      for (final d in current)
        d.startDayOffset * _minutesPerDay + d.startTime.inMinutes,
    ];
    final last = current.last;
    bounds.add(
      last.startDayOffset * _minutesPerDay +
          last.startTime.inMinutes +
          last.durationMinutes,
    );

    final lower = boundary == 0
        ? _nightStartMinutes
        : bounds[boundary - 1] + _minShiftMinutes;
    final upper = boundary == current.length
        ? _nightEndMinutes
        : bounds[boundary + 1] - _minShiftMinutes;
    if (lower > upper) return current;
    final snapped = (newMinutes / _snapMinutes).round() * _snapMinutes;
    final value = snapped.clamp(lower, upper);
    if (value == bounds[boundary]) return current;

    final next = [...bounds];
    next[boundary] = value;
    return [
      for (var i = 0; i < current.length; i++)
        () {
          final start = next[i];
          return current[i].copyWith(
            slotId: () => null,
            startTime: Duration(minutes: start % _minutesPerDay),
            startDayOffset: start >= _minutesPerDay ? 1 : 0,
            durationMinutes: next[i + 1] - start,
          );
        }(),
    ];
  }

  /// Builds concrete UTC shifts for [night] only (marked manual) or rotating forward [nights] days.
  List<GeneratedShift> build({
    required DateTime fromNight,
    required List<NightShiftDraft> drafts,
    required bool applyForward,
    int nights = 30,
  }) {
    final k = drafts.length;
    if (k == 0 || nights <= 0) return const [];
    final totalNights = applyForward ? nights : 1;
    final start = DateTime.utc(fromNight.year, fromNight.month, fromNight.day);
    final out = <GeneratedShift>[];

    for (var t = 0; t < totalNights; t++) {
      final night = DateTime.utc(start.year, start.month, start.day + t);
      for (var j = 0; j < k; j++) {
        final d = drafts[j];
        final guardSource = drafts[(j - (t % k) + k) % k];
        final begin = _time.instantFor(
          nightDate: night,
          timeOfDay: d.startTime,
          dayOffset: d.startDayOffset,
        );
        out.add(
          GeneratedShift(
            slotId: t == 0 ? d.slotId : (applyForward ? null : d.slotId),
            start: begin,
            end: begin.add(Duration(minutes: d.durationMinutes)),
            guardIds: guardSource.guardIds,
            source: t == 0 ? ShiftSource.manual : ShiftSource.generated,
          ),
        );
      }
    }
    return out;
  }

  /// Checks cross-place double-bookings for all projected shifts.
  List<({String guardId, Shift otherShift})> findCrossPlaceConflicts({
    required String placeId,
    required List<GeneratedShift> projected,
    required List<Shift> allShifts,
  }) {
    final otherByGuard = <String, List<Shift>>{};
    for (final s in allShifts) {
      if (s.placeId == placeId) continue;
      for (final guardId in s.guardIds) {
        (otherByGuard[guardId] ??= <Shift>[]).add(s);
      }
    }
    final conflicts = <({String guardId, Shift otherShift})>[];
    for (final g in projected) {
      for (final gid in g.guardIds) {
        final hits = _overlap.conflictsWith(
          allShifts: otherByGuard[gid] ?? const <Shift>[],
          guardId: gid,
          start: g.start,
          end: g.end,
        );
        for (final hit in hits) {
          conflicts.add((guardId: gid, otherShift: hit));
        }
      }
    }
    return conflicts;
  }
}

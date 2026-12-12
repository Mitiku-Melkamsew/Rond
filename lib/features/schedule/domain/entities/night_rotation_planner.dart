import 'package:equatable/equatable.dart';

import '../../../../core/time/community_time.dart';
import '../../../places/domain/entities/slot.dart';
import 'overlap.dart';
import 'shift.dart';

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
            final mins = s.end.difference(s.start).inMinutes.clamp(1, 1440);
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

  /// Splits the night window evenly across [count] drafts, preserving existing guard assignments round-robin.
  List<NightShiftDraft> splitEqually({
    required List<NightShiftDraft> current,
    required int count,
  }) {
    if (current.isEmpty || count < 1) return current;
    final totalStartMin =
        current.first.startDayOffset * 1440 + current.first.startTime.inMinutes;
    final last = current.last;
    final totalEndMin =
        last.startDayOffset * 1440 +
        last.startTime.inMinutes +
        last.durationMinutes;
    final totalDuration = (totalEndMin - totalStartMin).clamp(count, 1440);
    final baseMinutes = totalDuration ~/ count;
    final remainder = totalDuration % count;

    final out = <NightShiftDraft>[];
    var cursor = totalStartMin;
    for (var i = 0; i < count; i++) {
      final dur = baseMinutes + (i == count - 1 ? remainder : 0);
      final dayOffset = cursor >= 1440 ? 1 : 0;
      final minuteOfDay = cursor % 1440;
      out.add(
        NightShiftDraft(
          slotId: null,
          startTime: Duration(
            hours: minuteOfDay ~/ 60,
            minutes: minuteOfDay % 60,
          ),
          startDayOffset: dayOffset,
          durationMinutes: dur,
          guardIds: i < current.length
              ? List<String>.of(current[i].guardIds)
              : const [],
        ),
      );
      cursor += dur;
    }
    return out;
  }

  /// Re-divides [current] across the same night window after a shift is
  /// removed, so the night does not suddenly end earlier.
  List<NightShiftDraft> fitToWindow({
    required List<NightShiftDraft> current,
    required int startMinutes,
    required int endMinutes,
  }) {
    if (current.isEmpty) return current;
    final total = (endMinutes - startMinutes).clamp(current.length, 1440);
    final base = total ~/ current.length;
    final remainder = total % current.length;
    var cursor = startMinutes;
    return [
      for (var i = 0; i < current.length; i++)
        () {
          final duration = base + (i == current.length - 1 ? remainder : 0);
          final draft = current[i].copyWith(
            slotId: () => null,
            startTime: Duration(minutes: cursor % 1440),
            startDayOffset: cursor >= 1440 ? 1 : 0,
            durationMinutes: duration,
          );
          cursor += duration;
          return draft;
        }(),
    ];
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
      for (final d in current) d.startDayOffset * 1440 + d.startTime.inMinutes,
    ];
    final last = current.last;
    bounds.add(
      last.startDayOffset * 1440 +
          last.startTime.inMinutes +
          last.durationMinutes,
    );

    final lower = boundary == 0 ? 720 : bounds[boundary - 1] + 30;
    final upper = boundary == current.length ? 2160 : bounds[boundary + 1] - 30;
    if (lower > upper) return current;
    final snapped = (newMinutes / 5).round() * 5;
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
            startTime: Duration(minutes: start % 1440),
            startDayOffset: start >= 1440 ? 1 : 0,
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

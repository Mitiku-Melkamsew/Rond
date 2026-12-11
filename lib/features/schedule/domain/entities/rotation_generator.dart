import '../../../../core/time/community_time.dart';
import '../../../places/domain/entities/place.dart';
import '../../../places/domain/entities/slot.dart';
import 'rotation_guard.dart';
import 'shift.dart';

/// BR-1, BR-1b, BR-2, BR-3 (SRS 3.2 to 3.4), ROT-1..3. Pure, no I/O.
class RotationGenerator {
  const RotationGenerator(this._time);
  final CommunityTime _time;

  List<GeneratedShift> generate({
    required Place place,
    required List<Slot> slots,
    required List<RotationGuard> guards,
    required DateTime fromNight,
    required int nights,
    required Set<SlotNight> existing,
    required Map<String, int> lastSlotIndexByGuard,
    Map<String, int> initialSlotIndexByGuard = const {},
  }) {
    final sorted = [...slots]..sort((a, b) => a.position.compareTo(b.position));
    final k = sorted.length;
    if (k == 0 || nights <= 0) return const [];

    final rotating = guards.where((x) => x.fixedSlotId == null).toList()
      ..sort(
        (a, b) =>
            (a.rotationOrder ?? 1 << 30).compareTo(b.rotationOrder ?? 1 << 30),
      );
    final fixed = guards.where((x) => x.fixedSlotId != null).toList();
    final slotIdxById = {for (var j = 0; j < k; j++) sorted[j].id: j};
    final fixedSlotIndices = <int>{
      for (final f in fixed)
        if (slotIdxById[f.fixedSlotId] != null) slotIdxById[f.fixedSlotId]!,
    };
    // BR-2: slots staffed by fixed guards are skipped by rotating guards,
    // unless every slot has a fixed guard.
    final rotatable = [
      for (var j = 0; j < k; j++)
        if (!fixedSlotIndices.contains(j)) j,
    ];
    final cycle = rotatable.isNotEmpty
        ? rotatable
        : [for (var j = 0; j < k; j++) j];
    final m = cycle.length;

    int nextCyclePosAfter(int rawIdx) {
      final idx = cycle.indexWhere((j) => j > rawIdx);
      return idx >= 0 ? idx : 0;
    }

    final start = DateTime.utc(fromNight.year, fromNight.month, fromNight.day);
    final basePos = <String, int>{}; // position in `cycle`
    final night0Override = <String, int>{};
    if (initialSlotIndexByGuard.isNotEmpty) {
      final load = List<int>.filled(k, 0);
      for (final f in fixed) {
        final j = slotIdxById[f.fixedSlotId];
        if (j != null) load[j]++;
      }
      final unassigned = <RotationGuard>[];
      for (final r in rotating) {
        final picked = initialSlotIndexByGuard[r.userId];
        if (picked == null) {
          unassigned.add(r);
        } else {
          final idx = ((picked % k) + k) % k;
          final pos = cycle.indexOf(idx);
          if (pos >= 0) {
            basePos[r.userId] = pos;
            load[idx]++;
          } else {
            night0Override[r.userId] = idx;
            basePos[r.userId] = (nextCyclePosAfter(idx) - 1 + m) % m;
          }
        }
      }
      for (final r in unassigned) {
        var bestSlot = cycle.first;
        for (final j in cycle.skip(1)) {
          if (load[j] < load[bestSlot]) bestSlot = j;
        }
        basePos[r.userId] = cycle.indexOf(bestSlot);
        load[bestSlot]++;
      }
    } else if (lastSlotIndexByGuard.isEmpty) {
      for (var i = 0; i < rotating.length; i++) {
        basePos[rotating[i].userId] = i % m;
      }
    } else {
      final load = List<int>.filled(k, 0);
      for (final f in fixed) {
        final j = slotIdxById[f.fixedSlotId];
        if (j != null) load[j]++;
      }
      final newcomers = <RotationGuard>[];
      for (final r in rotating) {
        final last = lastSlotIndexByGuard[r.userId];
        if (last == null) {
          newcomers.add(r);
        } else {
          final pos = cycle.indexOf(last);
          final nextPos = pos >= 0 ? (pos + 1) % m : nextCyclePosAfter(last);
          basePos[r.userId] = nextPos;
          load[cycle[nextPos]]++;
        }
      }
      for (final r in newcomers) {
        var bestSlot = cycle.first;
        for (final j in cycle.skip(1)) {
          if (load[j] < load[bestSlot]) bestSlot = j;
        }
        basePos[r.userId] = cycle.indexOf(bestSlot);
        load[bestSlot]++;
      }
    }

    int slotIndexFor(String userId, int nightOffset) {
      if (nightOffset == 0 && night0Override.containsKey(userId)) {
        return night0Override[userId]!;
      }
      return cycle[(basePos[userId]! + nightOffset) % m];
    }

    final out = <GeneratedShift>[];
    for (var t = 0; t < nights; t++) {
      final night = DateTime.utc(start.year, start.month, start.day + t);
      for (var j = 0; j < k; j++) {
        final slot = sorted[j];
        if (existing.contains(SlotNight(slot.id, night))) continue;
        final ids = <String>{
          for (final r in rotating)
            if (slotIndexFor(r.userId, t) == j) r.userId,
          for (final f in fixed)
            if (f.fixedSlotId == slot.id) f.userId,
        };
        final begin = _time.instantFor(
          nightDate: night,
          timeOfDay: slot.startTime,
          dayOffset: slot.startDayOffset,
        );
        out.add(
          GeneratedShift(
            slotId: slot.id,
            start: begin,
            end: begin.add(Duration(minutes: slot.durationMinutes)),
            guardIds: ids.toList(),
          ),
        );
      }
    }
    return out;
  }
}

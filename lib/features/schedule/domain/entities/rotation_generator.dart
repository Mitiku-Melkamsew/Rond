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
    final g = place.guardsPerSlot < 1 ? 1 : place.guardsPerSlot;

    final rotating = guards.where((x) => x.fixedSlotId == null).toList()
      ..sort(
        (a, b) =>
            (a.rotationOrder ?? 1 << 30).compareTo(b.rotationOrder ?? 1 << 30),
      );
    final fixed = guards.where((x) => x.fixedSlotId != null).toList();

    final start = DateTime.utc(fromNight.year, fromNight.month, fromNight.day);
    final base = <String, int>{}; // slot index on night 0
    if (initialSlotIndexByGuard.isNotEmpty) {
      final load = List<int>.filled(k, 0);
      final slotIdxById = {for (var j = 0; j < k; j++) sorted[j].id: j};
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
          base[r.userId] = idx;
          load[idx]++;
        }
      }
      for (final r in unassigned) {
        var best = 0;
        for (var j = 1; j < k; j++) {
          if (load[j] < load[best]) best = j;
        }
        base[r.userId] = best;
        load[best]++;
      }
    } else if (lastSlotIndexByGuard.isEmpty) {
      final anchor = DateTime.utc(
        place.rotationAnchorDate.year,
        place.rotationAnchorDate.month,
        place.rotationAnchorDate.day,
      );
      final d = start.difference(anchor).inDays;
      for (var i = 0; i < rotating.length; i++) {
        base[rotating[i].userId] = ((i ~/ g) + d) % k;
      }
    } else {
      final load = List<int>.filled(k, 0);
      final slotIdxById = {for (var j = 0; j < k; j++) sorted[j].id: j};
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
          final idx = (last + 1) % k;
          base[r.userId] = idx;
          load[idx]++;
        }
      }
      for (final r in newcomers) {
        var best = 0;
        for (var j = 1; j < k; j++) {
          if (load[j] < load[best]) best = j;
        }
        base[r.userId] = best;
        load[best]++;
      }
    }

    final out = <GeneratedShift>[];
    for (var t = 0; t < nights; t++) {
      final night = DateTime.utc(start.year, start.month, start.day + t);
      for (var j = 0; j < k; j++) {
        final slot = sorted[j];
        if (existing.contains(SlotNight(slot.id, night))) continue;
        final ids = <String>{
          for (final r in rotating)
            if ((base[r.userId]! + t) % k == j) r.userId,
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
            nightDate: night,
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

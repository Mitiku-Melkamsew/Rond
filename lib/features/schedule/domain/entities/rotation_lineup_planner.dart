import '../../../members/domain/entities/member_item.dart';
import '../../../places/domain/entities/slot.dart';
import 'night_view.dart';
import 'shift.dart';

/// Pure rotation-setup helper: seeds today's guard-to-slot lineup, checks
/// chronological slot ordering, and predicts 3-day paired progression.
abstract final class RotationLineupPlanner {
  static int slotStartMinutes(Slot s) =>
      s.startDayOffset * 1440 + s.startTime.inMinutes;

  static List<Slot> chronologicalOrder(List<Slot> slots) =>
      [...slots]
        ..sort((a, b) => slotStartMinutes(a).compareTo(slotStartMinutes(b)));

  static bool isChronological(List<Slot> slots) {
    final chrono = chronologicalOrder(slots);
    for (var i = 0; i < slots.length; i++) {
      if (slots[i].id != chrono[i].id) return false;
    }
    return true;
  }

  static ({Map<String, String> slotByUser, Set<String> fixedUsers})
  seedInitialLineup({
    required List<Slot> sortedSlots,
    required List<MemberItem> activeGuards,
    required List<Shift> shifts,
    required NightViewBuilder nights,
    required DateTime now,
  }) {
    final slotByUser = <String, String>{};
    final fixedUsers = <String>{};
    if (sortedSlots.isEmpty || activeGuards.isEmpty) {
      return (slotByUser: slotByUser, fixedUsers: fixedUsers);
    }
    final activeIds = {for (final g in activeGuards) g.user.id};
    final validSlotIds = {for (final s in sortedSlots) s.id};

    for (final item in activeGuards) {
      final fixed = item.membership.fixedSlotId;
      if (fixed != null && validSlotIds.contains(fixed)) {
        slotByUser[item.user.id] = fixed;
        fixedUsers.add(item.user.id);
      }
    }

    if (shifts.isNotEmpty) {
      final tonight = nights.activeOrUpcomingNight(now, sortedSlots);
      for (final s in shifts) {
        if (nights.nightOf(s.start) != tonight ||
            s.slotId == null ||
            !validSlotIds.contains(s.slotId)) {
          continue;
        }
        for (final id in s.guardIds) {
          if (activeIds.contains(id) && !fixedUsers.contains(id)) {
            slotByUser.putIfAbsent(id, () => s.slotId!);
          }
        }
      }
    }

    if (slotByUser.length <= fixedUsers.length) {
      final fixedSlotIds = {
        for (final id in fixedUsers)
          if (slotByUser[id] != null) slotByUser[id]!,
      };
      final rotatableSlots = [
        for (final s in sortedSlots)
          if (!fixedSlotIds.contains(s.id)) s,
      ];
      final targetSlots = rotatableSlots.isNotEmpty
          ? rotatableSlots
          : sortedSlots;
      final rotating = [
        for (final g in activeGuards)
          if (!fixedUsers.contains(g.user.id) &&
              g.membership.rotationOrder != null)
            g,
      ];
      for (var i = 0; i < rotating.length && i < targetSlots.length; i++) {
        slotByUser[rotating[i].user.id] = targetSlots[i].id;
      }
    }
    return (slotByUser: slotByUser, fixedUsers: fixedUsers);
  }

  static bool isLineupComplete({
    required List<Slot> slots,
    required List<MemberItem> activeGuards,
    required Map<String, String> slotByUser,
  }) {
    if (slots.isEmpty || activeGuards.isEmpty) return true;
    final coveredSlots = {
      for (final s in slots)
        if (slotByUser.values.contains(s.id)) s.id,
    }.length;
    final unassignedCount = activeGuards
        .where((g) => !slotByUser.containsKey(g.user.id))
        .length;
    return activeGuards.length >= slots.length
        ? coveredSlots == slots.length
        : unassignedCount == 0;
  }

  static List<String> previewNamesForSlot({
    required List<Slot> slots,
    required List<MemberItem> activeGuards,
    required Map<String, String> slotByUser,
    required Set<String> fixedUsers,
    required int nightOffset,
    required int slotIdx,
  }) {
    if (slots.isEmpty) return const [];
    final targetSlot = slots[slotIdx];
    final fixedSlotIds = {
      for (final uid in fixedUsers)
        if (slotByUser[uid] != null) slotByUser[uid]!,
    };
    final rotatable = [
      for (final s in slots)
        if (!fixedSlotIds.contains(s.id)) s,
    ];
    final cycle = rotatable.isNotEmpty ? rotatable : slots;
    final names = <String>[];
    for (final g in activeGuards) {
      final sid = slotByUser[g.user.id];
      if (sid == null) continue;
      if (fixedUsers.contains(g.user.id)) {
        if (sid == targetSlot.id) {
          names.add('${g.user.displayName} (Fixed)');
        }
      } else {
        final cyclePos = cycle.indexWhere((s) => s.id == sid);
        if (cyclePos >= 0) {
          if (cycle[(cyclePos + nightOffset) % cycle.length].id ==
              targetSlot.id) {
            names.add(g.user.displayName);
          }
        } else {
          final rawIdx = slots.indexWhere((s) => s.id == sid);
          if (rawIdx >= 0) {
            if (nightOffset == 0) {
              if (sid == targetSlot.id) names.add(g.user.displayName);
            } else {
              var nextPos = cycle.indexWhere(
                (s) => slots.indexWhere((x) => x.id == s.id) > rawIdx,
              );
              if (nextPos < 0) nextPos = 0;
              if (cycle[(nextPos + nightOffset - 1) % cycle.length].id ==
                  targetSlot.id) {
                names.add(g.user.displayName);
              }
            }
          }
        }
      }
    }
    return names;
  }

  static Map<String, int> initialSlotIndexByGuard({
    required List<Slot> slots,
    required Map<String, String> slotByUser,
    required Set<String> fixedUsers,
  }) {
    final slotIdxById = {for (var i = 0; i < slots.length; i++) slots[i].id: i};
    return {
      for (final e in slotByUser.entries)
        if (!fixedUsers.contains(e.key) && slotIdxById[e.value] != null)
          e.key: slotIdxById[e.value]!,
    };
  }
}

import 'package:equatable/equatable.dart';

import '../../../../core/time/community_time.dart';
import '../../../../core/time/community_time_format.dart';
import '../../../members/domain/entities/app_user.dart';
import 'shift.dart';

enum AffectedChange { added, removed }

class AffectedGuard extends Equatable {
  const AffectedGuard({
    required this.userId,
    required this.shiftId,
    required this.change,
  });

  final String userId;
  final String shiftId;
  final AffectedChange change;

  @override
  List<Object?> get props => [userId, shiftId, change];
}

/// One line of the "tell these guards" reminder (AFF-1). Built when a change is saved.
class AffectedRow extends Equatable {
  const AffectedRow({
    required this.name,
    required this.phone,
    required this.description,
  });

  final String name;
  final String phone;
  final String description;

  @override
  List<Object?> get props => [name, phone, description];
}

/// AFF-1..3. Compares assignments before and after a change; only upcoming shifts count.
/// The result is a reminder for the coordinator and is never stored.
class AffectedGuardsCalculator {
  const AffectedGuardsCalculator();

  List<AffectedGuard> compute(
    List<Shift> before,
    List<Shift> after,
    DateTime now,
  ) {
    final b = {for (final s in before) s.id: s};
    final a = {for (final s in after) s.id: s};
    final out = <AffectedGuard>[];
    for (final id in {...b.keys, ...a.keys}) {
      final ref = a[id] ?? b[id]!;
      if (!ref.end.isAfter(now)) continue;
      final gb = b[id]?.guardIds.toSet() ?? <String>{};
      final ga = a[id]?.guardIds.toSet() ?? <String>{};
      for (final u in ga.difference(gb)) {
        out.add(
          AffectedGuard(userId: u, shiftId: id, change: AffectedChange.added),
        );
      }
      for (final u in gb.difference(ga)) {
        out.add(
          AffectedGuard(userId: u, shiftId: id, change: AffectedChange.removed),
        );
      }
    }
    return out;
  }
}

/// Groups [items] by guard so each affected guard appears once even across multiple nights.
List<AffectedRow> summarizeAffectedRows({
  required List<AffectedGuard> items,
  required Shift? Function(String shiftId) shiftById,
  required AppUser? Function(String userId) userById,
  required String Function(Shift s) placeNameFor,
  required CommunityTime time,
}) {
  final byUser = <String, List<({AffectedGuard item, Shift shift})>>{};
  for (final a in items) {
    final s = shiftById(a.shiftId);
    if (s == null || userById(a.userId) == null) continue;
    byUser.putIfAbsent(a.userId, () => []).add((item: a, shift: s));
  }

  final rows = <AffectedRow>[];
  for (final entry in byUser.entries) {
    final u = userById(entry.key)!;
    final changes = entry.value
      ..sort((a, b) => a.shift.start.compareTo(b.shift.start));
    if (changes.length == 1) {
      final c = changes.single;
      final added = c.item.change == AffectedChange.added;
      final place = placeNameFor(c.shift);
      rows.add(
        AffectedRow(
          name: u.displayName,
          phone: u.phone,
          description:
              '${added ? 'Added to' : 'Removed from'} $place · ${time.dayRange(c.shift.start, c.shift.end)}',
        ),
      );
      continue;
    }
    final first = changes.first.shift;
    final place = placeNameFor(first);
    final added = changes
        .where((c) => c.item.change == AffectedChange.added)
        .length;
    final removed = changes.length - added;
    final detail = switch ((added > 0, removed > 0)) {
      (true, true) => '$added added, $removed removed',
      (true, false) => '$added added',
      (false, true) => '$removed removed',
      (false, false) => '',
    };
    rows.add(
      AffectedRow(
        name: u.displayName,
        phone: u.phone,
        description:
            '$place: ${changes.length} shifts changed ($detail · from ${time.dayRange(first.start, first.end)})',
      ),
    );
  }
  return rows;
}

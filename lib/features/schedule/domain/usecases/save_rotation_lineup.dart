import '../../../../core/result/result.dart';
import '../../../members/domain/entities/member_item.dart';
import '../../../members/domain/entities/membership.dart';
import '../../../members/domain/usecases/update_membership.dart';
import '../../../places/domain/entities/slot.dart';
import '../entities/rotation_lineup_planner.dart';

/// Persists updated fixed-slot / rotation-order memberships from Step 2 ("Today's shifts")
/// and returns the initial rotating slot indices per guard for [PreviewRotation].
class SaveRotationLineup {
  SaveRotationLineup(this._updateMembership);
  final UpdateMembership _updateMembership;

  Future<Result<Map<String, int>>> call({
    required List<Slot> slots,
    required List<MemberItem> activeGuards,
    required Map<String, String> slotByUser,
    required Set<String> fixedUsers,
  }) async {
    if (activeGuards.isNotEmpty) {
      final orderedRotating = <MemberItem>[];
      for (final s in slots) {
        for (final g in activeGuards) {
          if (slotByUser[g.user.id] == s.id &&
              !fixedUsers.contains(g.user.id)) {
            orderedRotating.add(g);
          }
        }
      }
      for (final g in activeGuards) {
        if (slotByUser[g.user.id] == null && !fixedUsers.contains(g.user.id)) {
          orderedRotating.add(g);
        }
      }
      final newOrderByUser = {
        for (var i = 0; i < orderedRotating.length; i++)
          orderedRotating[i].user.id: i,
      };

      for (final g in activeGuards) {
        final m = g.membership;
        final wantFixed = fixedUsers.contains(g.user.id)
            ? slotByUser[g.user.id]
            : null;
        final wantOrder = wantFixed == null ? newOrderByUser[g.user.id] : null;
        if (m.fixedSlotId == wantFixed && m.rotationOrder == wantOrder) {
          continue;
        }
        final res = await _updateMembership(
          Membership(
            id: m.id,
            placeId: m.placeId,
            userId: m.userId,
            isCoordinator: m.isCoordinator,
            isGuard: true,
            rotationOrder: null,
            fixedSlotId: wantFixed,
          ),
        );
        if (res is Err<void>) return Err(res.failure);
      }

      for (final g in orderedRotating) {
        final m = g.membership;
        final wantOrder = newOrderByUser[g.user.id];
        if (m.fixedSlotId == null && m.rotationOrder == wantOrder) continue;
        final res = await _updateMembership(
          Membership(
            id: m.id,
            placeId: m.placeId,
            userId: m.userId,
            isCoordinator: m.isCoordinator,
            isGuard: true,
            rotationOrder: wantOrder,
            fixedSlotId: null,
          ),
        );
        if (res is Err<void>) return Err(res.failure);
      }
    }

    return Ok(
      RotationLineupPlanner.initialSlotIndexByGuard(
        slots: slots,
        slotByUser: slotByUser,
        fixedUsers: fixedUsers,
      ),
    );
  }
}

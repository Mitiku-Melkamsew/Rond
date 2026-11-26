import '../../../../core/data/app_database.dart';
import '../../domain/entities/membership.dart';

abstract final class MembershipModel {
  static Membership fromRow(MembershipRow r) => Membership(
    id: r.id,
    placeId: r.placeId,
    userId: r.userId,
    isCoordinator: r.isCoordinator,
    isGuard: r.isGuard,
    rotationOrder: r.rotationOrder,
    fixedSlotId: r.fixedSlotId,
  );
}

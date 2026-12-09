import '../../../../core/data/app_database.dart';
import '../../domain/entities/current_user.dart';

abstract final class CurrentUserModel {
  static CurrentUser fromRows(
    UserRow user,
    List<MembershipRow> coordinatedMemberships,
  ) => CurrentUser(
    id: user.id,
    firstName: user.firstName,
    lastName: user.lastName,
    name: user.name,
    phone: user.phone,
    isGeneralAdmin: user.isGeneralAdmin,
    coordinatorPlaceIds: {for (final m in coordinatedMemberships) m.placeId},
    hasSmartphone: user.hasSmartphone,
    unavailableUntil: user.unavailableUntil?.toUtc(),
    unavailableReason: user.unavailableReason,
  );
}

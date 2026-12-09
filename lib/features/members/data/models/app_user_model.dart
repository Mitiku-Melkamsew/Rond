import '../../../../core/data/app_database.dart';
import '../../domain/entities/app_user.dart';

abstract final class AppUserModel {
  static AppUser fromRow(UserRow r) => AppUser(
    id: r.id,
    firstName: r.firstName,
    lastName: r.lastName,
    name: r.name,
    phone: r.phone,
    isGeneralAdmin: r.isGeneralAdmin,
    hasSmartphone: r.hasSmartphone,
    isActive: r.isActive,
    unavailableUntil: r.unavailableUntil?.toUtc(),
    unavailableReason: r.unavailableReason,
  );
}

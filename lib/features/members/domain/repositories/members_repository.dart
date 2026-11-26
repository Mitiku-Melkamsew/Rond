import '../../../../core/result/result.dart';
import '../entities/app_user.dart';
import '../entities/membership.dart';

abstract interface class MembersRepository {
  Stream<List<AppUser>> watchUsers();
  Stream<List<Membership>> watchMemberships();

  Future<Result<void>> addMember({
    required String placeId,
    required String userId,
    required bool isGuard,
    bool isCoordinator = false,
    int? rotationOrder,
  });

  Future<Result<void>> updateMembership({
    required String id,
    required bool isGuard,
    required bool isCoordinator,
    int? rotationOrder,
    String? fixedSlotId,
  });

  Future<Result<void>> removeMember(String membershipId);

  /// Swaps the rotation order of two guards (three steps, because order is unique per place).
  Future<Result<void>> swapRotationOrder(Membership a, Membership b);

  // General admin only (enforced by Edge Functions and column grants on the server).
  Future<Result<void>> createUser({
    required String firstName,
    required String lastName,
    required String phone,
    required bool hasSmartphone,
    String? password,
    bool isGeneralAdmin = false,
  });

  Future<Result<void>> updateUser({
    required String userId,
    required String firstName,
    required String lastName,
    required String phone,
    required bool hasSmartphone,
    required bool isGeneralAdmin,
    required bool isActive,
  });

  Future<Result<void>> resetPassword({
    required String userId,
    required String password,
  });

  Future<Result<void>> setUserActive({
    required String userId,
    required bool active,
  });
}

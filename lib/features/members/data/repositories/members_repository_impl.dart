import '../../../../core/data/write_helpers.dart';
import '../../../../core/result/result.dart';
import '../../../../core/text/name_casing.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/entities/membership.dart';
import '../../domain/repositories/members_repository.dart';
import '../datasources/members_local_datasource.dart';
import '../datasources/members_remote_datasource.dart';

class MembersRepositoryImpl implements MembersRepository {
  MembersRepositoryImpl(this._local, this._remote);
  final MembersLocalDataSource _local;
  final MembersRemoteDataSource _remote;

  @override
  Stream<List<AppUser>> watchUsers() => _local.watchUsers();

  @override
  Stream<List<Membership>> watchMemberships() => _local.watchMemberships();

  @override
  Future<Result<void>> addMember({
    required String placeId,
    required String userId,
    required bool isGuard,
    bool isCoordinator = false,
    int? rotationOrder,
  }) => guardedWrite(
    () => _remote.addMember(
      placeId: placeId,
      userId: userId,
      isGuard: isGuard,
      isCoordinator: isCoordinator,
      rotationOrder: rotationOrder,
    ),
  );

  @override
  Future<Result<void>> updateMembership({
    required String id,
    required bool isGuard,
    required bool isCoordinator,
    int? rotationOrder,
    String? fixedSlotId,
  }) => guardedWrite(
    () => _remote.updateMembership(
      id: id,
      isGuard: isGuard,
      isCoordinator: isCoordinator,
      rotationOrder: rotationOrder,
      fixedSlotId: fixedSlotId,
    ),
    expectRows: true,
  );

  @override
  Future<Result<void>> removeMember(String membershipId) =>
      guardedWrite(() => _remote.removeMember(membershipId), expectRows: true);

  @override
  Future<Result<void>> swapRotationOrder(Membership a, Membership b) async {
    final oa = a.rotationOrder, ob = b.rotationOrder;
    if (oa == null || ob == null) return const Ok<void>(null);
    Future<Result<void>> setOrder(String id, int? order) => guardedWrite(
      () => _remote.setRotationOrder(id, order),
      expectRows: true,
    );
    // order is unique per place, so go through null: a -> null, b -> oa, a -> ob
    for (final step in [
      () => setOrder(a.id, null),
      () => setOrder(b.id, oa),
      () => setOrder(a.id, ob),
    ]) {
      final r = await step();
      if (r is Err<void>) return r;
    }
    return const Ok<void>(null);
  }

  @override
  Future<Result<void>> createUser({
    required String firstName,
    required String lastName,
    required String phone,
    required bool hasSmartphone,
    String? password,
    bool isGeneralAdmin = false,
  }) => guardedWrite(
    () => _remote.createUser(
      firstName: NameCasing.normalizeForDb(firstName),
      lastName: NameCasing.normalizeForDb(lastName),
      fullName: NameCasing.joinForDb(firstName, lastName),
      phone: phone,
      hasSmartphone: hasSmartphone,
      password: password,
      isGeneralAdmin: isGeneralAdmin,
    ),
  );

  @override
  Future<Result<void>> updateUser({
    required String userId,
    required String firstName,
    required String lastName,
    required String phone,
    required bool hasSmartphone,
    required bool isGeneralAdmin,
    required bool isActive,
  }) => guardedWrite(
    () => _remote.updateUser(
      userId: userId,
      firstName: NameCasing.normalizeForDb(firstName),
      lastName: NameCasing.normalizeForDb(lastName),
      fullName: NameCasing.joinForDb(firstName, lastName),
      phone: phone,
      hasSmartphone: hasSmartphone,
      isGeneralAdmin: isGeneralAdmin,
      isActive: isActive,
    ),
    expectRows: true,
  );

  @override
  Future<Result<void>> resetPassword({
    required String userId,
    required String password,
  }) => guardedWrite(
    () => _remote.resetPassword(userId: userId, password: password),
  );

  @override
  Future<Result<void>> setUserActive({
    required String userId,
    required bool active,
  }) => guardedWrite(
    () => _remote.setUserActive(userId: userId, active: active),
    expectRows: true,
  );

  @override
  Future<Result<void>> setUserAvailability({
    required String userId,
    DateTime? until,
    String? reason,
  }) => guardedWrite(
    () => _remote.setUserAvailability(
      userId: userId,
      until: until,
      reason: reason,
    ),
  );
}

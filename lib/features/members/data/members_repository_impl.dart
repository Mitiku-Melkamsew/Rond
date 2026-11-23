import 'package:drift/drift.dart';

import '../../../core/data/app_database.dart';
import '../domain/member.dart';
import '../domain/members_repository.dart';

class MembersRepositoryImpl implements MembersRepository {
  MembersRepositoryImpl(this._db);
  final AppDatabase _db;

  @override
  Stream<List<AppUser>> watchUsers() =>
      (_db.select(
        _db.users,
      )..orderBy([(t) => OrderingTerm.asc(t.name)])).watch().map(
        (rows) => [
          for (final r in rows)
            AppUser(
              id: r.id,
              name: r.name,
              phone: r.phone,
              isGeneralAdmin: r.isGeneralAdmin,
              hasSmartphone: r.hasSmartphone,
              isActive: r.isActive,
            ),
        ],
      );

  @override
  Stream<List<Membership>> watchMemberships() => _db
      .select(_db.memberships)
      .watch()
      .map(
        (rows) => [
          for (final r in rows)
            Membership(
              id: r.id,
              placeId: r.placeId,
              userId: r.userId,
              isCoordinator: r.isCoordinator,
              isGuard: r.isGuard,
              rotationOrder: r.rotationOrder,
              fixedSlotId: r.fixedSlotId,
            ),
        ],
      );
}

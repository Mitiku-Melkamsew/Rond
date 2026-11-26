import 'package:drift/drift.dart';

import '../../../../core/data/app_database.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/entities/membership.dart';
import '../models/app_user_model.dart';
import '../models/membership_model.dart';

abstract interface class MembersLocalDataSource {
  Stream<List<AppUser>> watchUsers();
  Stream<List<Membership>> watchMemberships();
}

class DriftMembersLocalDataSource implements MembersLocalDataSource {
  DriftMembersLocalDataSource(this._db);
  final AppDatabase _db;

  @override
  Stream<List<AppUser>> watchUsers() =>
      (_db.select(_db.users)..orderBy([(t) => OrderingTerm.asc(t.name)]))
          .watch()
          .map((rows) => [for (final r in rows) AppUserModel.fromRow(r)]);

  @override
  Stream<List<Membership>> watchMemberships() => _db
      .select(_db.memberships)
      .watch()
      .map((rows) => [for (final r in rows) MembershipModel.fromRow(r)]);
}

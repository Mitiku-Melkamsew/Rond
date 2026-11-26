import 'package:drift/drift.dart';

import '../../../../core/data/app_database.dart';
import '../../domain/entities/current_user.dart';
import '../models/current_user_model.dart';

abstract interface class AuthLocalDataSource {
  Stream<SyncStateRow?> watchSyncState();
  Future<CurrentUser?> loadActiveUser(String userId);
  Future<void> clearSnapshot();
}

class DriftAuthLocalDataSource implements AuthLocalDataSource {
  DriftAuthLocalDataSource(this._db);
  final AppDatabase _db;

  @override
  Stream<SyncStateRow?> watchSyncState() =>
      _db.select(_db.syncStates).watchSingleOrNull();

  @override
  Future<CurrentUser?> loadActiveUser(String userId) async {
    final user = await (_db.select(
      _db.users,
    )..where((t) => t.id.equals(userId))).getSingleOrNull();
    if (user == null || !user.isActive) return null;
    final coordinated =
        await (_db.select(_db.memberships)..where(
              (m) => m.userId.equals(userId) & m.isCoordinator.equals(true),
            ))
            .get();
    return CurrentUserModel.fromRows(user, coordinated);
  }

  @override
  Future<void> clearSnapshot() => _db.clearSnapshot();
}

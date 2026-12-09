import 'package:drift/drift.dart';

import '../../../../core/data/app_database.dart';
import '../../domain/entities/current_user.dart';
import '../models/current_user_model.dart';

abstract interface class AuthLocalDataSource {
  Stream<SyncStateRow?> watchSyncState();
  Future<CurrentUser?> loadActiveUser(String userId);
  Future<void> updateLocalUserProfile({
    required String userId,
    required String firstName,
    required String lastName,
    required String fullName,
    required String phone,
  }) async {}
  Future<void> saveLocalAvailability({
    required String userId,
    required DateTime? until,
    required String? reason,
    required bool queuePending,
    required DateTime now,
  }) async {}
  Future<PendingAvailabilityRow?> loadPendingAvailability() async => null;
  Future<void> clearPendingAvailability() async {}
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
  Future<void> updateLocalUserProfile({
    required String userId,
    required String firstName,
    required String lastName,
    required String fullName,
    required String phone,
  }) => (_db.update(_db.users)..where((t) => t.id.equals(userId))).write(
    UsersCompanion(
      firstName: Value(firstName),
      lastName: Value(lastName),
      name: Value(fullName),
      phone: Value(phone),
    ),
  );

  @override
  Future<void> saveLocalAvailability({
    required String userId,
    required DateTime? until,
    required String? reason,
    required bool queuePending,
    required DateTime now,
  }) => _db.transaction(() async {
    await (_db.update(_db.users)..where((t) => t.id.equals(userId))).write(
      UsersCompanion(
        unavailableUntil: Value(until?.toUtc()),
        unavailableReason: Value(until == null ? null : reason),
      ),
    );
    if (queuePending) {
      await _db
          .into(_db.pendingAvailabilities)
          .insertOnConflictUpdate(
            PendingAvailabilitiesCompanion.insert(
              id: const Value(1),
              isUnavailable: until != null,
              untilDate: Value(until?.toUtc()),
              reason: Value(until == null ? null : reason),
              updatedAt: now.toUtc(),
            ),
          );
    } else {
      await _db.delete(_db.pendingAvailabilities).go();
    }
  });

  @override
  Future<PendingAvailabilityRow?> loadPendingAvailability() =>
      _db.select(_db.pendingAvailabilities).getSingleOrNull();

  @override
  Future<void> clearPendingAvailability() =>
      _db.delete(_db.pendingAvailabilities).go();

  @override
  Future<void> clearSnapshot() => _db.clearSnapshot();
}

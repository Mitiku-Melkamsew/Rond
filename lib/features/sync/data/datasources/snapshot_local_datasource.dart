import 'package:drift/drift.dart';

import '../../../../core/data/app_database.dart';
import '../models/snapshot_payload.dart';

abstract interface class SnapshotLocalDataSource {
  Future<DateTime> replaceFromJson(Map<String, dynamic> j);
  Stream<DateTime?> watchLastSynced();
}

/// Replaces the whole local copy from a get_snapshot() document in ONE transaction (SYN-1).
class DriftSnapshotLocalDataSource implements SnapshotLocalDataSource {
  DriftSnapshotLocalDataSource(
    this._db, {
    void Function(String zone)? onTimeZone,
  }) : _onTimeZone = onTimeZone;

  final AppDatabase _db;
  final void Function(String zone)? _onTimeZone;

  @override
  Future<DateTime> replaceFromJson(Map<String, dynamic> j) async {
    final payload = SnapshotPayload.fromJson(j);
    await _db.transaction(() async {
      await (_db.delete(
        _db.offlineAlarmOverrides,
      )..where((t) => t.clearOnSync.equals(true))).go();
      await _db.delete(_db.shiftGuards).go();
      await _db.delete(_db.shifts).go();
      await _db.delete(_db.memberships).go();
      await _db.delete(_db.announcements).go();
      await _db.delete(_db.placeSlots).go();
      await _db.delete(_db.places).go();
      await _db.delete(_db.users).go();

      await _db.batch((b) {
        b.insertAll(_db.users, payload.users);
        b.insertAll(_db.places, payload.places);
        b.insertAll(_db.placeSlots, payload.placeSlots);
        b.insertAll(_db.memberships, payload.memberships);
        b.insertAll(_db.shifts, payload.shifts);
        b.insertAll(_db.shiftGuards, payload.shiftGuards);
        b.insertAll(_db.announcements, payload.announcements);
      });

      await _db
          .into(_db.appSettingsTable)
          .insertOnConflictUpdate(
            AppSettingsTableCompanion.insert(
              id: const Value(1),
              timeZone: payload.timeZone,
            ),
          );
      await _db
          .into(_db.syncStates)
          .insertOnConflictUpdate(
            SyncStatesCompanion.insert(
              id: const Value(1),
              lastSyncedAt: Value(payload.syncedAt),
              currentUserId: Value(payload.currentUserId),
            ),
          );
    });
    _onTimeZone?.call(payload.timeZone);
    return payload.syncedAt;
  }

  @override
  Stream<DateTime?> watchLastSynced() => _db
      .select(_db.syncStates)
      .watchSingleOrNull()
      .map((r) => r?.lastSyncedAt?.toUtc());
}

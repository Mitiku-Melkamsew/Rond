import 'package:drift/drift.dart';

import '../../../core/config/env.dart';
import '../../../core/data/app_database.dart';

/// Replaces the whole local copy from a get_snapshot() document in ONE transaction (SYN-1).
class SnapshotLocalSource {
  SnapshotLocalSource(this._db);
  final AppDatabase _db;

  List<Map<String, dynamic>> _rows(Map<String, dynamic> j, String key) =>
      ((j[key] as List?) ?? const []).cast<Map<String, dynamic>>();

  DateTime _ts(Object? v) => DateTime.parse(v as String).toUtc();

  /// Returns the server time of the snapshot.
  Future<DateTime> replaceFromJson(Map<String, dynamic> j) async {
    final syncedAt = _ts(j['synced_at']);
    await _db.transaction(() async {
      await _db.delete(_db.shiftGuards).go();
      await _db.delete(_db.shifts).go();
      await _db.delete(_db.memberships).go();
      await _db.delete(_db.announcements).go();
      await _db.delete(_db.placeSlots).go();
      await _db.delete(_db.places).go();
      await _db.delete(_db.users).go();

      await _db.batch((b) {
        b.insertAll(_db.users, [
          for (final r in _rows(j, 'users'))
            UsersCompanion.insert(
              id: r['id'] as String,
              name: r['name'] as String,
              phone: r['phone'] as String,
              isGeneralAdmin: r['is_general_admin'] as bool,
              hasSmartphone: r['has_smartphone'] as bool,
              isActive: r['is_active'] as bool,
            ),
        ]);
        b.insertAll(_db.places, [
          for (final r in _rows(j, 'places'))
            PlacesCompanion.insert(
              id: r['id'] as String,
              name: r['name'] as String,
              guardsPerSlot: r['guards_per_slot'] as int,
              rotationAnchorDate: r['rotation_anchor_date'] as String,
            ),
        ]);
        b.insertAll(_db.placeSlots, [
          for (final r in _rows(j, 'place_slots'))
            PlaceSlotsCompanion.insert(
              id: r['id'] as String,
              placeId: r['place_id'] as String,
              position: r['position'] as int,
              startTime: r['start_time'] as String,
              startDayOffset: r['start_day_offset'] as int,
              durationMinutes: r['duration_minutes'] as int,
            ),
        ]);
        b.insertAll(_db.memberships, [
          for (final r in _rows(j, 'memberships'))
            MembershipsCompanion.insert(
              id: r['id'] as String,
              placeId: r['place_id'] as String,
              userId: r['user_id'] as String,
              isCoordinator: r['is_coordinator'] as bool,
              isGuard: r['is_guard'] as bool,
              rotationOrder: Value(r['rotation_order'] as int?),
              fixedSlotId: Value(r['fixed_slot_id'] as String?),
            ),
        ]);
        b.insertAll(_db.shifts, [
          for (final r in _rows(j, 'shifts'))
            ShiftsCompanion.insert(
              id: r['id'] as String,
              placeId: r['place_id'] as String,
              slotId: Value(r['slot_id'] as String?),
              nightDate: Value(r['night_date'] as String?),
              startAt: _ts(r['start_at']),
              endAt: _ts(r['end_at']),
              source: r['source'] as String,
            ),
        ]);
        b.insertAll(_db.shiftGuards, [
          for (final r in _rows(j, 'shift_guards'))
            ShiftGuardsCompanion.insert(
              shiftId: r['shift_id'] as String,
              userId: r['user_id'] as String,
            ),
        ]);
        b.insertAll(_db.announcements, [
          for (final r in _rows(j, 'announcements'))
            AnnouncementsCompanion.insert(
              id: r['id'] as String,
              placeId: Value(r['place_id'] as String?),
              title: r['title'] as String,
              body: r['body'] as String,
              createdAt: _ts(r['created_at']),
            ),
        ]);
      });

      final settings = j['app_settings'] as Map<String, dynamic>?;
      await _db
          .into(_db.appSettingsTable)
          .insertOnConflictUpdate(
            AppSettingsTableCompanion.insert(
              id: const Value(1),
              timeZone:
                  (settings?['time_zone'] as String?) ?? Env.defaultTimeZone,
            ),
          );
      await _db
          .into(_db.syncStates)
          .insertOnConflictUpdate(
            SyncStatesCompanion.insert(
              id: const Value(1),
              lastSyncedAt: Value(syncedAt),
              currentUserId: Value(j['current_user_id'] as String?),
            ),
          );
    });
    return syncedAt;
  }
}

import 'package:drift/drift.dart';

import '../../../../core/data/app_database.dart';
import '../../../../core/text/name_casing.dart';
import '../../domain/entities/shift_change.dart';
import '../models/snapshot_payload.dart';

abstract interface class SnapshotLocalDataSource {
  Future<DateTime> replaceFromJson(Map<String, dynamic> j);
  Stream<DateTime?> watchLastSynced();
  Stream<List<ShiftChange>> watchShiftChanges() => Stream.value(const []);
  Future<void> markShiftChangesSeen() async {}
}

/// Replaces the whole local copy from a get_snapshot() document in ONE transaction (SYN-1).
class DriftSnapshotLocalDataSource implements SnapshotLocalDataSource {
  DriftSnapshotLocalDataSource(
    this._db, {
    void Function(String zone)? onTimeZone,
  }) : _onTimeZone = onTimeZone;

  final AppDatabase _db;
  final void Function(String zone)? _onTimeZone;

  static ShiftChangeKind _parseKind(String raw) => switch (raw) {
    'removed' => ShiftChangeKind.removed,
    'added' => ShiftChangeKind.added,
    _ => ShiftChangeKind.changed,
  };

  @override
  Future<DateTime> replaceFromJson(Map<String, dynamic> j) async {
    final payload = SnapshotPayload.fromJson(j);
    await _db.transaction(() async {
      final prevSync = await _db.select(_db.syncStates).getSingleOrNull();
      final me = payload.currentUserId;
      final shouldDiff =
          me != null &&
          prevSync?.lastSyncedAt != null &&
          prevSync?.currentUserId == me;

      final diffRows = <ShiftChangesCompanion>[];
      final clearChangeIds = <String>[];
      if (shouldDiff) {
        final now = payload.syncedAt;
        final oldPlaceRows = await _db.select(_db.places).get();
        final oldPlaceNames = {
          for (final p in oldPlaceRows) p.id: NameCasing.titleCase(p.name),
        };
        final newPlaceNames = {
          for (final p in payload.places)
            p.id.value: NameCasing.titleCase(p.name.value),
        };

        final myGuardRows = await (_db.select(
          _db.shiftGuards,
        )..where((g) => g.userId.equals(me))).get();
        final myOldShiftIds = {for (final g in myGuardRows) g.shiftId};
        final oldShifts = myOldShiftIds.isEmpty
            ? const <ShiftRow>[]
            : await (_db.select(
                _db.shifts,
              )..where((s) => s.id.isIn(myOldShiftIds))).get();

        final myNewShiftIds = {
          for (final g in payload.shiftGuards)
            if (g.userId.value == me) g.shiftId.value,
        };
        final newShifts = [
          for (final s in payload.shifts)
            if (myNewShiftIds.contains(s.id.value) &&
                s.endAt.value.toUtc().isAfter(now))
              s,
        ];

        final matchedNewIds = <String>{};
        for (final oldS in oldShifts) {
          if (!oldS.endAt.toUtc().isAfter(now)) continue;
          ShiftsCompanion? match;
          for (final n in newShifts) {
            if (n.id.value == oldS.id) {
              match = n;
              break;
            }
          }
          if (match == null && oldS.slotId != null) {
            for (final n in newShifts) {
              if (matchedNewIds.contains(n.id.value)) continue;
              if (n.placeId.value == oldS.placeId &&
                  n.slotId.value == oldS.slotId &&
                  n.startAt.value
                          .toUtc()
                          .difference(oldS.startAt.toUtc())
                          .abs() <
                      const Duration(hours: 12)) {
                match = n;
                break;
              }
            }
          }
          if (match != null) {
            matchedNewIds.add(match.id.value);
            clearChangeIds.add('rem_${oldS.id}');
            clearChangeIds.add('rem_${match.id.value}');
            final oldStart = oldS.startAt.toUtc();
            final oldEnd = oldS.endAt.toUtc();
            final newStart = match.startAt.value.toUtc();
            final newEnd = match.endAt.value.toUtc();
            if (oldStart != newStart || oldEnd != newEnd) {
              diffRows.add(
                ShiftChangesCompanion.insert(
                  id: 'chg_${match.id.value}',
                  shiftId: match.id.value,
                  placeId: match.placeId.value,
                  placeName:
                      newPlaceNames[match.placeId.value] ??
                      oldPlaceNames[oldS.placeId] ??
                      '',
                  kind: 'changed',
                  oldStartAt: Value(oldStart),
                  oldEndAt: Value(oldEnd),
                  newStartAt: Value(newStart),
                  newEndAt: Value(newEnd),
                  detectedAt: now,
                  seen: const Value(false),
                ),
              );
            }
          } else {
            diffRows.add(
              ShiftChangesCompanion.insert(
                id: 'rem_${oldS.id}',
                shiftId: oldS.id,
                placeId: oldS.placeId,
                placeName:
                    newPlaceNames[oldS.placeId] ??
                    oldPlaceNames[oldS.placeId] ??
                    '',
                kind: 'removed',
                oldStartAt: Value(oldS.startAt.toUtc()),
                oldEndAt: Value(oldS.endAt.toUtc()),
                newStartAt: const Value.absent(),
                newEndAt: const Value.absent(),
                detectedAt: now,
                seen: const Value(false),
              ),
            );
          }
        }
      }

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
        for (final c in diffRows) {
          b.insert(_db.shiftChanges, c, mode: InsertMode.insertOrReplace);
        }
      });

      if (clearChangeIds.isNotEmpty) {
        await (_db.delete(
          _db.shiftChanges,
        )..where((t) => t.id.isIn(clearChangeIds))).go();
      }
      final cutoff = payload.syncedAt.subtract(const Duration(days: 1));
      await (_db.delete(_db.shiftChanges)..where(
            (t) =>
                (t.newEndAt.isNotNull() & t.newEndAt.isSmallerThanValue(cutoff)) |
                (t.newEndAt.isNull() & t.oldEndAt.isSmallerThanValue(cutoff)),
          ))
          .go();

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

  @override
  Stream<List<ShiftChange>> watchShiftChanges() =>
      (_db.select(_db.shiftChanges)
            ..orderBy([(t) => OrderingTerm.desc(t.detectedAt)]))
          .watch()
          .map(
            (rows) => [
              for (final r in rows)
                ShiftChange(
                  id: r.id,
                  shiftId: r.shiftId,
                  placeId: r.placeId,
                  placeName: r.placeName,
                  kind: _parseKind(r.kind),
                  oldStart: r.oldStartAt?.toUtc(),
                  oldEnd: r.oldEndAt?.toUtc(),
                  newStart: r.newStartAt?.toUtc(),
                  newEnd: r.newEndAt?.toUtc(),
                  detectedAt: r.detectedAt.toUtc(),
                  seen: r.seen,
                ),
            ],
          );

  @override
  Future<void> markShiftChangesSeen() => (_db.update(
    _db.shiftChanges,
  )..where((t) => t.seen.equals(false))).write(
    const ShiftChangesCompanion(seen: Value(true)),
  );
}

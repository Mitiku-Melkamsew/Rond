import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../../core/data/app_database.dart';
import '../../../../core/text/name_casing.dart';
import '../../../../core/util/combine_latest.dart';
import '../../domain/entities/shift_change.dart';
import '../models/snapshot_payload.dart';

abstract interface class SnapshotLocalDataSource {
  Future<DateTime> replaceFromJson(Map<String, dynamic> j);
  Stream<DateTime?> watchLastSynced();
  Stream<List<ShiftChange>> watchShiftChanges() => Stream.value(const []);
  Future<void> markShiftChangesSeen({String? placeId, bool? forMe}) async {}
}

/// Replaces the whole local copy from a get_snapshot() document in ONE transaction (SYN-1).
class DriftSnapshotLocalDataSource implements SnapshotLocalDataSource {
  DriftSnapshotLocalDataSource(
    this._db, {
    void Function(String zone)? onTimeZone,
  }) : _onTimeZone = onTimeZone;

  final AppDatabase _db;
  final void Function(String zone)? _onTimeZone;

  /// The last snapshot written, without its timestamp. A sync that brings nothing
  /// new only moves the last-synced time instead of deleting and re-inserting every
  /// table, which would make every watched query and screen refresh.
  String? _lastDigest;

  static ShiftChangeKind _parseKind(String raw) => switch (raw) {
    'removed' => ShiftChangeKind.removed,
    'added' => ShiftChangeKind.added,
    'assigned' => ShiftChangeKind.assigned,
    'availability' => ShiftChangeKind.availabilityChanged,
    _ => ShiftChangeKind.changed,
  };

  @override
  Future<DateTime> replaceFromJson(Map<String, dynamic> j) async {
    final digest = jsonEncode(Map<String, dynamic>.of(j)..remove('synced_at'));
    if (digest == _lastDigest) {
      final prev = await _db.select(_db.syncStates).getSingleOrNull();
      if (prev?.lastSyncedAt != null &&
          prev?.currentUserId == j['current_user_id']) {
        final at = DateTime.parse(j['synced_at'] as String).toUtc();
        await _db
            .into(_db.syncStates)
            .insertOnConflictUpdate(
              SyncStatesCompanion.insert(
                id: const Value(1),
                lastSyncedAt: Value(at),
                currentUserId: Value(prev?.currentUserId),
              ),
            );
        return at;
      }
    }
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

        final meUser = payload.users.where((u) => u.id.value == me).firstOrNull;
        final isGa = meUser?.isGeneralAdmin.value ?? false;
        final managedPlaceIds = {
          for (final m in payload.memberships)
            if (m.userId.value == me && (isGa || m.isCoordinator.value))
              m.placeId.value,
        };
        final manager = isGa || managedPlaceIds.isNotEmpty;

        final oldGuardRows = await _db.select(_db.shiftGuards).get();
        final oldUsers = await _db.select(_db.users).get();
        final oldUsersById = {for (final user in oldUsers) user.id: user};
        final oldGuardsByShift = <String, Set<String>>{};
        for (final g in oldGuardRows) {
          (oldGuardsByShift[g.shiftId] ??= <String>{}).add(g.userId);
        }
        final newGuardsByShift = <String, Set<String>>{};
        for (final g in payload.shiftGuards) {
          (newGuardsByShift[g.shiftId.value] ??= <String>{}).add(
            g.userId.value,
          );
        }

        bool inScope(String placeId, String shiftId, bool old) => manager
            ? (isGa || managedPlaceIds.contains(placeId))
            : ((old ? oldGuardsByShift : newGuardsByShift)[shiftId] ??
                      const <String>{})
                  .contains(me);

        final allOldShifts = await _db.select(_db.shifts).get();
        final oldShiftIds = {for (final s in allOldShifts) s.id};
        final oldShifts = [
          for (final s in allOldShifts)
            if (s.endAt.toUtc().isAfter(now) && inScope(s.placeId, s.id, true))
              s,
        ];
        final newShifts = [
          for (final s in payload.shifts)
            if (s.endAt.value.toUtc().isAfter(now) &&
                inScope(s.placeId.value, s.id.value, false))
              s,
        ];

        final matchedNewIds = <String>{};
        final newShiftsById = {for (final n in newShifts) n.id.value: n};
        for (final oldS in oldShifts) {
          ShiftsCompanion? match = newShiftsById[oldS.id];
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
            for (final id in [oldS.id, match.id.value]) {
              clearChangeIds.addAll(['chg_$id', 'rem_$id', 'add_$id']);
            }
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
                  forMe: Value(
                    (oldGuardsByShift[oldS.id] ?? const <String>{}).contains(
                          me,
                        ) ||
                        (newGuardsByShift[match.id.value] ?? const <String>{})
                            .contains(me),
                  ),
                ),
              );
            }
          } else {
            clearChangeIds.addAll(['chg_${oldS.id}', 'add_${oldS.id}']);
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
                forMe: Value(
                  (oldGuardsByShift[oldS.id] ?? const <String>{}).contains(me),
                ),
              ),
            );
          }
        }

        // Shifts that did not exist on the previous sync.
        for (final n in newShifts) {
          if (matchedNewIds.contains(n.id.value)) continue;
          if (oldShiftIds.contains(n.id.value)) {
            final wasAssigned =
                (oldGuardsByShift[n.id.value] ?? const <String>{}).contains(me);
            final isAssigned =
                (newGuardsByShift[n.id.value] ?? const <String>{}).contains(me);
            if (!manager && !wasAssigned && isAssigned) {
              diffRows.add(
                ShiftChangesCompanion.insert(
                  id: 'asg_${n.id.value}',
                  shiftId: n.id.value,
                  placeId: n.placeId.value,
                  placeName: newPlaceNames[n.placeId.value] ?? '',
                  kind: 'assigned',
                  oldStartAt: const Value.absent(),
                  oldEndAt: const Value.absent(),
                  newStartAt: Value(n.startAt.value.toUtc()),
                  newEndAt: Value(n.endAt.value.toUtc()),
                  detectedAt: now,
                  seen: const Value(false),
                  forMe: const Value(true),
                ),
              );
            }
            continue;
          }
          diffRows.add(
            ShiftChangesCompanion.insert(
              id: 'add_${n.id.value}',
              shiftId: n.id.value,
              placeId: n.placeId.value,
              placeName: newPlaceNames[n.placeId.value] ?? '',
              kind: 'added',
              oldStartAt: const Value.absent(),
              oldEndAt: const Value.absent(),
              newStartAt: Value(n.startAt.value.toUtc()),
              newEndAt: Value(n.endAt.value.toUtc()),
              detectedAt: now,
              seen: const Value(false),
              forMe: Value(
                (newGuardsByShift[n.id.value] ?? const <String>{}).contains(me),
              ),
            ),
          );
        }

        if (manager) {
          for (final user in payload.users) {
            final userId = user.id.value;
            if (userId == me) continue;
            final oldUser = oldUsersById[userId];
            if (oldUser == null) continue;

            final oldUntil = oldUser.unavailableUntil?.toUtc();
            final newUntil = user.unavailableUntil.value?.toUtc();
            final reasonChanged =
                oldUser.unavailableReason != user.unavailableReason.value;
            if (oldUntil == newUntil && !reasonChanged) continue;

            final placeIds = {
              for (final membership in payload.memberships)
                if (membership.userId.value == userId &&
                    managedPlaceIds.contains(membership.placeId.value))
                  membership.placeId.value,
            };
            for (final placeId in placeIds) {
              diffRows.add(
                ShiftChangesCompanion.insert(
                  id: 'avl_${userId}_$placeId',
                  shiftId: userId,
                  placeId: placeId,
                  placeName: newPlaceNames[placeId] ?? '',
                  kind: 'availability',
                  oldStartAt: Value(oldUntil),
                  oldEndAt: const Value.absent(),
                  newStartAt: Value(newUntil),
                  newEndAt: const Value.absent(),
                  detectedAt: now,
                  seen: const Value(false),
                  forMe: const Value(false),
                ),
              );
            }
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

      // A shift that still exists cleared its old notice above; do not delete
      // the notice we just created for its latest change.
      final keepIds = {for (final row in diffRows) row.id.value};
      clearChangeIds.removeWhere(keepIds.contains);
      if (clearChangeIds.isNotEmpty) {
        await (_db.delete(
          _db.shiftChanges,
        )..where((t) => t.id.isIn(clearChangeIds))).go();
      }
      final cutoff = payload.syncedAt.subtract(const Duration(days: 1));
      // Availability notices have no end time, so they are aged out by when
      // they were detected instead of by the shift they refer to.
      final availabilityCutoff = payload.syncedAt.subtract(
        const Duration(days: 7),
      );
      await (_db.delete(_db.shiftChanges)..where(
            (t) =>
                (t.kind.equals('availability') &
                    t.detectedAt.isSmallerThanValue(availabilityCutoff)) |
                (t.newEndAt.isNotNull() &
                    t.newEndAt.isSmallerThanValue(cutoff)) |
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
    _lastDigest = digest;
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
      combineLatest<List<ShiftChange>>(
        [
          (_db.select(
            _db.shiftChanges,
          )..orderBy([(t) => OrderingTerm.desc(t.detectedAt)])).watch(),
          _db.select(_db.users).watch(),
        ],
        (values) {
          final rows = values[0] as List<ShiftChangeRow>;
          final users = values[1] as List<UserRow>;
          final names = {
            for (final user in users) user.id: NameCasing.titleCase(user.name),
          };
          return [
            for (final row in rows)
              ShiftChange(
                id: row.id,
                shiftId: row.shiftId,
                placeId: row.placeId,
                placeName: row.placeName,
                kind: _parseKind(row.kind),
                oldStart: row.oldStartAt?.toUtc(),
                oldEnd: row.oldEndAt?.toUtc(),
                newStart: row.newStartAt?.toUtc(),
                newEnd: row.newEndAt?.toUtc(),
                detectedAt: row.detectedAt.toUtc(),
                seen: row.seen,
                forMe: row.forMe,
                subjectName: row.kind == 'availability'
                    ? names[row.shiftId]
                    : null,
              ),
          ];
        },
      );

  @override
  Future<void> markShiftChangesSeen({String? placeId, bool? forMe}) {
    final query = _db.update(_db.shiftChanges)
      ..where((t) => t.seen.equals(false));
    if (placeId != null) {
      query.where((t) => t.placeId.equals(placeId));
    }
    if (forMe != null) {
      query.where((t) => t.forMe.equals(forMe));
    }
    return query.write(const ShiftChangesCompanion(seen: Value(true)));
  }
}

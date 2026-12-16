import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rond/core/clock/clock.dart';
import 'package:rond/core/connectivity/connectivity_monitor.dart';
import 'package:rond/core/data/app_database.dart';
import 'package:rond/core/result/failure.dart';
import 'package:rond/core/result/result.dart';
import 'package:rond/features/auth/data/datasources/auth_local_datasource.dart';
import 'package:rond/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:rond/features/sync/data/datasources/snapshot_local_datasource.dart';
import 'package:rond/features/sync/data/datasources/snapshot_remote_datasource.dart';
import 'package:rond/features/sync/data/repositories/sync_repository_impl.dart';
import 'package:rond/features/sync/domain/entities/shift_change.dart';
import 'package:rond/features/sync/domain/usecases/sync_snapshot.dart';
import 'package:rond/features/sync/domain/usecases/watch_last_synced.dart';
import 'package:rond/features/sync/presentation/blocs/sync_status_bloc.dart';
import 'package:rond/features/sync/presentation/blocs/sync_status_event.dart';
import 'package:rond/features/sync/presentation/blocs/sync_status_state.dart';

class _MockSnapshotRemote extends Mock implements SnapshotRemoteDataSource {}

class _MockAuthRemote extends Mock implements AuthRemoteDataSource {}

class _MockSyncSnapshot extends Mock implements SyncSnapshot {}

class _MockWatchLastSynced extends Mock implements WatchLastSynced {}

class _MockConnectivity extends Mock implements ConnectivityMonitor {}

class _FixedClock implements Clock {
  _FixedClock(this.value);
  DateTime value;
  @override
  DateTime now() => value;
}

void main() {
  group('DriftSnapshotLocalDataSource shift diffing', () {
    test(
      'UPD-1 detects changed and removed future shifts and clears on markSeen',
      () async {
        final db = AppDatabase(NativeDatabase.memory());
        final local = DriftSnapshotLocalDataSource(db);

        Map<String, dynamic> doc({
          required String syncedAt,
          required List<Map<String, dynamic>> shifts,
          required List<Map<String, dynamic>> shiftGuards,
        }) => {
          'synced_at': syncedAt,
          'current_user_id': 'u1',
          'app_settings': {'time_zone': 'Africa/Addis_Ababa'},
          'users': [
            {
              'id': 'u1',
              'name': 'daniel tesfaye',
              'phone': '0911',
              'is_general_admin': false,
              'has_smartphone': true,
              'is_active': true,
            },
          ],
          'places': [
            {'id': 'p1', 'name': 'north gate'},
          ],
          'place_slots': const [],
          'memberships': const [],
          'shifts': shifts,
          'shift_guards': shiftGuards,
          'announcements': const [],
        };

        await local.replaceFromJson(
          doc(
            syncedAt: '2026-12-02T10:00:00Z',
            shifts: [
              {
                'id': 'sh1',
                'place_id': 'p1',
                'slot_id': null,
                'start_at': '2026-12-02T18:00:00Z',
                'end_at': '2026-12-03T00:00:00Z',
                'source': 'manual',
              },
              {
                'id': 'sh2',
                'place_id': 'p1',
                'slot_id': null,
                'start_at': '2026-12-03T18:00:00Z',
                'end_at': '2026-12-04T00:00:00Z',
                'source': 'manual',
              },
            ],
            shiftGuards: [
              {'shift_id': 'sh1', 'user_id': 'u1'},
              {'shift_id': 'sh2', 'user_id': 'u1'},
            ],
          ),
        );
        expect(await local.watchShiftChanges().first, isEmpty);

        // Second sync moves sh1 start by 1 hour and removes sh2.
        await local.replaceFromJson(
          doc(
            syncedAt: '2026-12-02T11:00:00Z',
            shifts: [
              {
                'id': 'sh1',
                'place_id': 'p1',
                'slot_id': null,
                'start_at': '2026-12-02T19:00:00Z',
                'end_at': '2026-12-03T01:00:00Z',
                'source': 'manual',
              },
            ],
            shiftGuards: [
              {'shift_id': 'sh1', 'user_id': 'u1'},
            ],
          ),
        );

        final changes = await local.watchShiftChanges().first;
        expect(changes, hasLength(2));
        final changed = changes.firstWhere(
          (c) => c.kind == ShiftChangeKind.changed,
        );
        expect(changed.shiftId, 'sh1');
        expect(changed.placeName, 'North Gate');
        expect(changed.oldStart, DateTime.utc(2026, 12, 2, 18));
        expect(changed.newStart, DateTime.utc(2026, 12, 2, 19));
        expect(changed.forMe, isTrue);

        final removed = changes.firstWhere(
          (c) => c.kind == ShiftChangeKind.removed,
        );
        expect(removed.shiftId, 'sh2');
        expect(removed.forMe, isTrue);

        await local.markShiftChangesSeen();
        final seenChanges = await local.watchShiftChanges().first;
        expect(seenChanges.every((c) => c.seen), isTrue);

        await db.close();
      },
    );

    test(
      'UPD-2 coordinator gets a named place update when a guard changes availability',
      () async {
        final db = AppDatabase(NativeDatabase.memory());
        final local = DriftSnapshotLocalDataSource(db);

        Map<String, dynamic> doc({
          required String syncedAt,
          String? guardUntil,
          String? guardReason,
        }) => {
          'synced_at': syncedAt,
          'current_user_id': 'u0',
          'app_settings': {'time_zone': 'Africa/Addis_Ababa'},
          'users': [
            {
              'id': 'u0',
              'name': 'coordinator zero',
              'phone': '091100',
              'is_general_admin': false,
              'has_smartphone': true,
              'is_active': true,
            },
            {
              'id': 'u1',
              'name': 'guard one',
              'phone': '091101',
              'is_general_admin': false,
              'has_smartphone': true,
              'is_active': true,
              'unavailable_until': guardUntil,
              'unavailable_reason': guardReason,
            },
          ],
          'places': [
            {'id': 'p1', 'name': 'north gate'},
          ],
          'place_slots': const [],
          'memberships': [
            {
              'id': 'm0',
              'place_id': 'p1',
              'user_id': 'u0',
              'is_coordinator': true,
              'is_guard': false,
              'rotation_order': null,
              'fixed_slot_id': null,
            },
            {
              'id': 'm1',
              'place_id': 'p1',
              'user_id': 'u1',
              'is_coordinator': false,
              'is_guard': true,
              'rotation_order': 0,
              'fixed_slot_id': null,
            },
          ],
          'shifts': const [],
          'shift_guards': const [],
          'announcements': const [],
        };

        await local.replaceFromJson(doc(syncedAt: '2026-12-02T10:00:00Z'));
        await local.replaceFromJson(
          doc(
            syncedAt: '2026-12-02T11:00:00Z',
            guardUntil: '2026-12-05T00:00:00Z',
            guardReason: 'Travel',
          ),
        );

        final change = (await local.watchShiftChanges().first).single;
        expect(change.kind, ShiftChangeKind.availabilityChanged);
        expect(change.placeId, 'p1');
        expect(change.placeName, 'North Gate');
        expect(change.subjectName, 'Guard One');
        expect(change.newStart, DateTime.utc(2026, 12, 5));
        expect(change.forMe, isFalse);

        await local.markShiftChangesSeen(placeId: 'p1', forMe: false);
        expect((await local.watchShiftChanges().first).single.seen, isTrue);
        await db.close();
      },
    );

    test('UPD-1 prunes availability updates older than a week', () async {
      final db = AppDatabase(NativeDatabase.memory());
      final local = DriftSnapshotLocalDataSource(db);

      Map<String, dynamic> doc({required String syncedAt}) => {
        'synced_at': syncedAt,
        'current_user_id': 'u0',
        'app_settings': {'time_zone': 'Africa/Addis_Ababa'},
        'users': [
          {
            'id': 'u0',
            'name': 'coordinator zero',
            'phone': '091100',
            'is_general_admin': false,
            'has_smartphone': true,
            'is_active': true,
          },
          {
            'id': 'u1',
            'name': 'guard one',
            'phone': '091101',
            'is_general_admin': false,
            'has_smartphone': true,
            'is_active': true,
          },
        ],
        'places': [
          {'id': 'p1', 'name': 'north gate'},
        ],
        'place_slots': const [],
        'memberships': [
          {
            'id': 'm0',
            'place_id': 'p1',
            'user_id': 'u0',
            'is_coordinator': true,
            'is_guard': false,
            'rotation_order': null,
            'fixed_slot_id': null,
          },
          {
            'id': 'm1',
            'place_id': 'p1',
            'user_id': 'u1',
            'is_coordinator': false,
            'is_guard': true,
            'rotation_order': 0,
            'fixed_slot_id': null,
          },
        ],
        'shifts': const [],
        'shift_guards': const [],
        'announcements': const [],
      };

      final syncedAt = DateTime.utc(2026, 12, 10, 10);
      await db
          .into(db.shiftChanges)
          .insert(
            ShiftChangesCompanion.insert(
              id: 'avl_old',
              shiftId: 'u1',
              placeId: 'p1',
              placeName: 'North Gate',
              kind: 'availability',
              detectedAt: syncedAt.subtract(const Duration(days: 8)),
            ),
          );
      await db
          .into(db.shiftChanges)
          .insert(
            ShiftChangesCompanion.insert(
              id: 'avl_recent',
              shiftId: 'u1',
              placeId: 'p1',
              placeName: 'North Gate',
              kind: 'availability',
              detectedAt: syncedAt.subtract(const Duration(days: 2)),
            ),
          );
      // A sync replaces the snapshot and ages out stale notices. Availability
      // rows have no shift end, so they are pruned by detection time.
      await local.replaceFromJson(doc(syncedAt: '2026-12-10T10:00:00Z'));

      final ids = (await local.watchShiftChanges().first)
          .map((c) => c.id)
          .toSet();
      expect(ids, contains('avl_recent'));
      expect(ids, isNot(contains('avl_old')));
      await db.close();
    });

    test(
      'UPD-1 guard gets notified when assigned to an existing shift',
      () async {
        final db = AppDatabase(NativeDatabase.memory());
        final local = DriftSnapshotLocalDataSource(db);

        Map<String, dynamic> doc({
          required String syncedAt,
          required String assignedGuard,
        }) => {
          'synced_at': syncedAt,
          'current_user_id': 'u1',
          'app_settings': {'time_zone': 'Africa/Addis_Ababa'},
          'users': [
            for (final id in ['u1', 'u2'])
              {
                'id': id,
                'name': 'guard $id',
                'phone': '0911$id',
                'is_general_admin': false,
                'has_smartphone': true,
                'is_active': true,
              },
          ],
          'places': [
            {'id': 'p1', 'name': 'north gate'},
          ],
          'place_slots': const [],
          'memberships': const [],
          'shifts': [
            {
              'id': 'sh1',
              'place_id': 'p1',
              'slot_id': null,
              'start_at': '2026-12-10T18:00:00Z',
              'end_at': '2026-12-11T00:00:00Z',
              'source': 'manual',
            },
          ],
          'shift_guards': [
            {'shift_id': 'sh1', 'user_id': assignedGuard},
          ],
          'announcements': const [],
        };

        await local.replaceFromJson(
          doc(syncedAt: '2026-12-02T10:00:00Z', assignedGuard: 'u2'),
        );
        await local.replaceFromJson(
          doc(syncedAt: '2026-12-02T11:00:00Z', assignedGuard: 'u1'),
        );

        final change = (await local.watchShiftChanges().first).single;
        expect(change.kind, ShiftChangeKind.assigned);
        expect(change.shiftId, 'sh1');
        expect(change.forMe, isTrue);
        expect(change.newStart, DateTime.utc(2026, 12, 10, 18));
        await db.close();
      },
    );

    test(
      'UPD-1 coordinator sees shifts for every guard and can mark them seen',
      () async {
        final db = AppDatabase(NativeDatabase.memory());
        final local = DriftSnapshotLocalDataSource(db);

        Map<String, dynamic> doc({
          required String syncedAt,
          required List<Map<String, dynamic>> shifts,
          required List<Map<String, dynamic>> shiftGuards,
        }) => {
          'synced_at': syncedAt,
          'current_user_id': 'u0',
          'app_settings': {'time_zone': 'Africa/Addis_Ababa'},
          'users': [
            for (final id in ['u0', 'u1', 'u2'])
              {
                'id': id,
                'name': 'guard $id',
                'phone': '0911$id',
                'is_general_admin': false,
                'has_smartphone': true,
                'is_active': true,
              },
          ],
          'places': [
            {'id': 'p1', 'name': 'north gate'},
          ],
          'place_slots': const [],
          'memberships': [
            {
              'id': 'm0',
              'place_id': 'p1',
              'user_id': 'u0',
              'is_coordinator': true,
              'is_guard': false,
              'rotation_order': null,
              'fixed_slot_id': null,
            },
            for (final id in ['u1', 'u2'])
              {
                'id': 'm$id',
                'place_id': 'p1',
                'user_id': id,
                'is_coordinator': false,
                'is_guard': true,
                'rotation_order': null,
                'fixed_slot_id': null,
              },
          ],
          'shifts': shifts,
          'shift_guards': shiftGuards,
          'announcements': const [],
        };

        await local.replaceFromJson(
          doc(
            syncedAt: '2026-12-02T10:00:00Z',
            shifts: [
              for (final row in [
                ('sh1', '2026-12-02T18:00:00Z', '2026-12-03T00:00:00Z'),
                ('sh2', '2026-12-03T00:00:00Z', '2026-12-03T06:00:00Z'),
                ('sh5', '2026-12-03T05:00:00Z', '2026-12-03T06:00:00Z'),
              ])
                {
                  'id': row.$1,
                  'place_id': 'p1',
                  'slot_id': null,
                  'start_at': row.$2,
                  'end_at': row.$3,
                  'source': 'manual',
                },
            ],
            shiftGuards: [
              {'shift_id': 'sh1', 'user_id': 'u1'},
              {'shift_id': 'sh2', 'user_id': 'u2'},
              {'shift_id': 'sh5', 'user_id': 'u0'},
            ],
          ),
        );

        await local.replaceFromJson(
          doc(
            syncedAt: '2026-12-02T11:00:00Z',
            shifts: [
              for (final row in [
                ('sh1', '2026-12-02T19:00:00Z', '2026-12-03T01:00:00Z'),
                ('sh3', '2026-12-03T02:00:00Z', '2026-12-03T03:00:00Z'),
                ('sh5', '2026-12-03T05:30:00Z', '2026-12-03T06:30:00Z'),
              ])
                {
                  'id': row.$1,
                  'place_id': 'p1',
                  'slot_id': null,
                  'start_at': row.$2,
                  'end_at': row.$3,
                  'source': 'manual',
                },
            ],
            shiftGuards: [
              {'shift_id': 'sh1', 'user_id': 'u1'},
              {'shift_id': 'sh3', 'user_id': 'u1'},
              {'shift_id': 'sh5', 'user_id': 'u0'},
            ],
          ),
        );

        final changes = await local.watchShiftChanges().first;
        expect(changes, hasLength(4));
        expect(
          changes.where((c) => c.kind == ShiftChangeKind.added).single.shiftId,
          'sh3',
        );
        expect(
          changes
              .where((c) => c.kind == ShiftChangeKind.removed)
              .single
              .shiftId,
          'sh2',
        );
        expect(changes.where((c) => c.forMe), hasLength(1));
        expect(changes.firstWhere((c) => c.forMe).shiftId, 'sh5');

        await local.markShiftChangesSeen(placeId: 'p1', forMe: false);
        final partlySeen = await local.watchShiftChanges().first;
        expect(partlySeen.where((c) => !c.seen), hasLength(1));
        expect(partlySeen.firstWhere((c) => !c.seen).shiftId, 'sh5');

        await local.markShiftChangesSeen(forMe: true);
        expect(
          (await local.watchShiftChanges().first).every((c) => c.seen),
          isTrue,
        );

        await db.close();
      },
    );
  });

  group('SyncRepositoryImpl pending availability flush', () {
    test(
      'SYN-5 flushes queued availability before fetching snapshot',
      () async {
        final db = AppDatabase(NativeDatabase.memory());
        final local = DriftSnapshotLocalDataSource(db);
        final authLocal = DriftAuthLocalDataSource(db);
        final snapshotRemote = _MockSnapshotRemote();
        final authRemote = _MockAuthRemote();

        final until = DateTime.utc(2026, 12, 10);
        await authLocal.saveLocalAvailability(
          userId: 'u1',
          until: until,
          reason: 'Travel',
          queuePending: true,
          now: DateTime.utc(2026, 12, 8),
        );
        expect(await authLocal.loadPendingAvailability(), isNotNull);

        when(
          () => authRemote.setMyAvailability(
            until: any(named: 'until'),
            reason: 'Travel',
          ),
        ).thenAnswer((_) async {});
        when(() => snapshotRemote.fetchSnapshot()).thenAnswer(
          (_) async => {
            'synced_at': '2026-12-08T12:00:00Z',
            'current_user_id': 'u1',
            'app_settings': {'time_zone': 'Africa/Addis_Ababa'},
            'users': [
              {
                'id': 'u1',
                'name': 'daniel tesfaye',
                'phone': '0911',
                'is_general_admin': false,
                'has_smartphone': true,
                'is_active': true,
                'unavailable_until': '2026-12-10T00:00:00Z',
                'unavailable_reason': 'Travel',
              },
            ],
            'places': const [],
            'place_slots': const [],
            'memberships': const [],
            'shifts': const [],
            'shift_guards': const [],
            'announcements': const [],
          },
        );

        final repo = SyncRepositoryImpl(
          snapshotRemote,
          local,
          authRemote: authRemote,
          authLocal: authLocal,
        );
        final res = await repo.sync();
        expect(res, isA<Ok<DateTime>>());
        final captured =
            verify(
                  () => authRemote.setMyAvailability(
                    until: captureAny(named: 'until'),
                    reason: 'Travel',
                  ),
                ).captured.single
                as DateTime?;
        expect(captured?.toUtc(), until);
        expect(await authLocal.loadPendingAvailability(), isNull);

        await db.close();
      },
    );
  });

  group('SyncStatusBloc retry scheduling', () {
    late _MockSyncSnapshot sync;
    late _MockWatchLastSynced watchLast;
    late _MockConnectivity connectivity;
    late StreamController<bool> connCtrl;
    late _FixedClock clock;

    setUp(() {
      sync = _MockSyncSnapshot();
      watchLast = _MockWatchLastSynced();
      connectivity = _MockConnectivity();
      connCtrl = StreamController<bool>.broadcast();
      clock = _FixedClock(DateTime.utc(2026, 12, 8, 12, 0));
      when(() => connectivity.isOnline).thenAnswer((_) async => true);
      when(() => connectivity.onChanged).thenAnswer((_) => connCtrl.stream);
      when(() => watchLast()).thenAnswer((_) => Stream.value(null));
    });

    tearDown(() => connCtrl.close());

    blocTest<SyncStatusBloc, SyncStatus>(
      'sets nextRetryAt on failure and retries automatically after delay',
      build: () {
        var calls = 0;
        when(() => sync()).thenAnswer((_) async {
          calls++;
          if (calls == 1) return const Err(ServerFailure('Timeout'));
          return Ok(DateTime.utc(2026, 12, 8, 12, 1));
        });
        return SyncStatusBloc(
          sync,
          watchLast,
          connectivity,
          clock: clock,
          retryDelay: const Duration(milliseconds: 50),
        );
      },
      act: (bloc) => bloc.add(const SyncRefreshRequested()),
      wait: const Duration(milliseconds: 120),
      verify: (bloc) {
        verify(() => sync()).called(2);
        expect(bloc.state.failure, isNull);
        expect(bloc.state.nextRetryAt, isNull);
      },
    );

    test(
      'SYN-3 populates nextRetryAt on sync error and clears on offline',
      () async {
        when(
          () => sync(),
        ).thenAnswer((_) async => const Err(ServerFailure('Down')));
        final bloc = SyncStatusBloc(
          sync,
          watchLast,
          connectivity,
          clock: clock,
          retryDelay: const Duration(minutes: 4),
        );
        bloc.add(const SyncRefreshRequested());
        await Future<void>.delayed(const Duration(milliseconds: 30));
        expect(bloc.state.nextRetryAt, DateTime.utc(2026, 12, 8, 12, 4));
        bloc.add(const SyncConnectivityChanged(false));
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(bloc.state.isOnline, isFalse);
        expect(bloc.state.nextRetryAt, isNull);
        await bloc.close();
      },
    );
  });
}

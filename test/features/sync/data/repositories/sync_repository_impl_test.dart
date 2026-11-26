import 'dart:async';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rond/core/data/app_database.dart';
import 'package:rond/core/result/failure.dart';
import 'package:rond/core/result/result.dart';
import 'package:rond/features/sync/data/datasources/snapshot_local_datasource.dart';
import 'package:rond/features/sync/data/datasources/snapshot_remote_datasource.dart';
import 'package:rond/features/sync/data/repositories/sync_repository_impl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _MockClient extends Mock implements SupabaseClient {}

class _FakeRpcBuilder<T> extends Fake implements PostgrestFilterBuilder<T> {
  _FakeRpcBuilder(this._run);
  final Future<T> Function() _run;

  @override
  Future<U> then<U>(
    FutureOr<U> Function(T value) onValue, {
    Function? onError,
  }) => _run().then(onValue, onError: onError);
}

void main() {
  late AppDatabase db;
  late _MockClient client;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    client = _MockClient();
  });

  tearDown(() => db.close());

  test(
    'SYN-1, SYN-3 SyncRepositoryImpl deduplicates concurrent syncs and maps offline error cleanly',
    () async {
      var calls = 0;
      when(() => client.rpc<dynamic>('get_snapshot')).thenAnswer(
        (_) => _FakeRpcBuilder(() async {
          calls++;
          await Future<void>.delayed(const Duration(milliseconds: 10));
          return <String, dynamic>{
            'synced_at': '2026-11-25T06:00:00Z',
            'current_user_id': 'u1',
            'app_settings': {'time_zone': 'Africa/Nairobi'},
          };
        }),
      );

      final repo = SyncRepositoryImpl(
        SupabaseSnapshotRemoteDataSource(client),
        DriftSnapshotLocalDataSource(db),
      );
      final results = await Future.wait([repo.sync(), repo.sync()]);
      expect(calls, 1);
      expect(results.every((r) => r is Ok<DateTime>), isTrue);
      expect(await repo.watchLastSynced().first, DateTime.utc(2026, 11, 25, 6));

      when(() => client.rpc<dynamic>('get_snapshot')).thenAnswer(
        (_) => _FakeRpcBuilder(
          () => Future<dynamic>.error(const SocketException('offline')),
        ),
      );
      final err = await repo.sync();
      expect((err as Err<DateTime>).failure, isA<OfflineFailure>());
    },
  );
}

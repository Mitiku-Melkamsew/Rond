import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rond/core/connectivity/connectivity_monitor.dart';
import 'package:rond/core/result/failure.dart';
import 'package:rond/core/result/result.dart';
import 'package:rond/features/sync/domain/usecases/sync_snapshot.dart';
import 'package:rond/features/sync/domain/usecases/watch_last_synced.dart';
import 'package:rond/features/sync/presentation/blocs/sync_status_bloc.dart';
import 'package:rond/features/sync/presentation/blocs/sync_status_event.dart';

class _MockSync extends Mock implements SyncSnapshot {}

class _MockWatchLast extends Mock implements WatchLastSynced {}

class _MockConnectivity extends Mock implements ConnectivityMonitor {}

void main() {
  test(
    'SYN-2, AUTH-6 clears lastSyncedAt on null emission, handles errors, and syncs when connectivity returns',
    () async {
      final sync = _MockSync();
      final watchLast = _MockWatchLast();
      final connectivity = _MockConnectivity();
      final lastController = StreamController<DateTime?>.broadcast();
      final connController = StreamController<bool>.broadcast();
      var online = false;

      when(() => watchLast()).thenAnswer((_) => lastController.stream);
      when(() => connectivity.isOnline).thenAnswer((_) async => online);
      when(
        () => connectivity.onChanged,
      ).thenAnswer((_) => connController.stream);
      when(
        () => sync(),
      ).thenAnswer((_) async => Ok(DateTime.utc(2026, 11, 25, 8)));

      final bloc = SyncStatusBloc(sync, watchLast, connectivity);
      await Future<void>.delayed(Duration.zero);

      // Offline refresh skips network sync call
      bloc.add(const SyncRefreshRequested());
      await Future<void>.delayed(Duration.zero);
      verifyNever(() => sync());
      expect(bloc.state.isOnline, isFalse);

      // Timestamp updates and clears to null on logout
      lastController.add(DateTime.utc(2026, 11, 25, 6));
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.lastSyncedAt, DateTime.utc(2026, 11, 25, 6));

      lastController.add(null);
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.lastSyncedAt, isNull);

      // Regaining connectivity triggers refresh automatically
      online = true;
      connController.add(true);
      await Future<void>.delayed(Duration.zero);
      verify(() => sync()).called(1);

      // Error on manual refresh records failure
      when(
        () => sync(),
      ).thenAnswer((_) async => const Err<DateTime>(ServerFailure('boom')));
      bloc.add(const SyncRefreshRequested());
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.failure, const ServerFailure('boom'));

      await bloc.close();
      await lastController.close();
      await connController.close();
    },
  );
}

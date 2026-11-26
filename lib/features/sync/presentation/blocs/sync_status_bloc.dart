import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/connectivity/connectivity_monitor.dart';
import '../../../../core/result/result.dart';
import '../../domain/usecases/sync_snapshot.dart';
import '../../domain/usecases/watch_last_synced.dart';
import 'sync_status_event.dart';
import 'sync_status_state.dart';

/// SYN-2: sync on app start, when connectivity returns, and on pull-to-refresh.
class SyncStatusBloc extends Bloc<SyncStatusEvent, SyncStatus> {
  SyncStatusBloc(this._sync, this._watchLastSynced, this._connectivity)
    : super(const SyncStatus()) {
    on<SyncStarted>(_onStarted);
    on<SyncConnectivityChanged>(_onConnectivityChanged);
    on<SyncRefreshRequested>(_onRefreshRequested);
    add(const SyncStarted());
  }

  final SyncSnapshot _sync;
  final WatchLastSynced _watchLastSynced;
  final ConnectivityMonitor _connectivity;

  Future<void> _onStarted(SyncStarted event, Emitter<SyncStatus> emit) async {
    final initialOnline = await _connectivity.isOnline;
    add(SyncConnectivityChanged(initialOnline));
    await Future.wait([
      emit.forEach<DateTime?>(
        _watchLastSynced(),
        onData: (t) =>
            state.copyWith(lastSyncedAt: t, clearLastSynced: t == null),
      ),
      emit.forEach<bool>(
        _connectivity.onChanged,
        onData: (online) {
          add(SyncConnectivityChanged(online));
          return state;
        },
      ),
    ]);
  }

  void _onConnectivityChanged(
    SyncConnectivityChanged event,
    Emitter<SyncStatus> emit,
  ) {
    final regained = event.isOnline && !state.isOnline;
    emit(state.copyWith(isOnline: event.isOnline));
    if (regained) add(const SyncRefreshRequested());
  }

  Future<void> _onRefreshRequested(
    SyncRefreshRequested event,
    Emitter<SyncStatus> emit,
  ) async {
    if (state.isSyncing) return;
    if (!await _connectivity.isOnline) {
      emit(state.copyWith(isOnline: false, isSyncing: false));
      return;
    }
    emit(state.copyWith(isOnline: true, isSyncing: true));
    final result = await _sync();
    emit(
      state.copyWith(
        isSyncing: false,
        failure: result is Err<DateTime> ? result.failure : null,
        clearFailure: result is Ok<DateTime>,
      ),
    );
  }
}

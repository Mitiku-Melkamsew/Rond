import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/clock/clock.dart';
import '../../../../core/connectivity/connectivity_monitor.dart';
import '../../../../core/result/result.dart';
import '../../domain/usecases/sync_snapshot.dart';
import '../../domain/usecases/watch_last_synced.dart';
import 'sync_status_event.dart';
import 'sync_status_state.dart';

/// SYN-2: sync on app start, when connectivity returns, and on pull-to-refresh.
class SyncStatusBloc extends Bloc<SyncStatusEvent, SyncStatus> {
  SyncStatusBloc(
    this._sync,
    this._watchLastSynced,
    this._connectivity, {
    Clock clock = const SystemClock(),
    Duration retryDelay = const Duration(minutes: 4),
  }) : _clock = clock,
       _retryDelay = retryDelay,
       super(const SyncStatus()) {
    on<SyncStarted>(_onStarted);
    on<SyncConnectivityChanged>(_onConnectivityChanged);
    on<SyncRefreshRequested>(_onRefreshRequested);
    add(const SyncStarted());
  }

  final SyncSnapshot _sync;
  final WatchLastSynced _watchLastSynced;
  final ConnectivityMonitor _connectivity;
  final Clock _clock;
  final Duration _retryDelay;
  Timer? _retryTimer;

  void _cancelRetry() {
    _retryTimer?.cancel();
    _retryTimer = null;
  }

  void _scheduleRetry() {
    _cancelRetry();
    _retryTimer = Timer(_retryDelay, () {
      if (!isClosed) add(const SyncRefreshRequested());
    });
  }

  @override
  Future<void> close() {
    _cancelRetry();
    return super.close();
  }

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
    if (!event.isOnline) _cancelRetry();
    emit(
      state.copyWith(
        isOnline: event.isOnline,
        clearNextRetry: !event.isOnline,
      ),
    );
    if (regained) add(const SyncRefreshRequested());
  }

  Future<void> _onRefreshRequested(
    SyncRefreshRequested event,
    Emitter<SyncStatus> emit,
  ) async {
    if (state.isSyncing) return;
    if (!await _connectivity.isOnline) {
      _cancelRetry();
      emit(
        state.copyWith(
          isOnline: false,
          isSyncing: false,
          clearNextRetry: true,
        ),
      );
      return;
    }
    _cancelRetry();
    emit(
      state.copyWith(
        isOnline: true,
        isSyncing: true,
        clearNextRetry: true,
      ),
    );
    final result = await _sync();
    if (result is Err<DateTime>) {
      final retryAt = _clock.now().add(_retryDelay);
      _scheduleRetry();
      emit(
        state.copyWith(
          isSyncing: false,
          failure: result.failure,
          nextRetryAt: retryAt,
        ),
      );
    } else {
      emit(
        state.copyWith(
          isSyncing: false,
          clearFailure: true,
          clearNextRetry: true,
        ),
      );
    }
  }
}

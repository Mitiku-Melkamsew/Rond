import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/connectivity/connectivity_monitor.dart';
import '../../../core/result/failure.dart';
import '../../../core/result/result.dart';
import '../domain/sync_usecases.dart';

class SyncStatus extends Equatable {
  const SyncStatus({
    this.lastSyncedAt,
    this.isOnline = true,
    this.isSyncing = false,
    this.failure,
  });
  final DateTime? lastSyncedAt;
  final bool isOnline;
  final bool isSyncing;
  final Failure? failure;

  SyncStatus copyWith({
    DateTime? lastSyncedAt,
    bool? isOnline,
    bool? isSyncing,
    Failure? failure,
    bool clearFailure = false,
  }) => SyncStatus(
    lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
    isOnline: isOnline ?? this.isOnline,
    isSyncing: isSyncing ?? this.isSyncing,
    failure: clearFailure ? null : (failure ?? this.failure),
  );

  @override
  List<Object?> get props => [
    lastSyncedAt,
    isOnline,
    isSyncing,
    failure?.message,
  ];
}

/// SYN-2: sync on app start (see HomeShell), when connectivity returns, and on pull-to-refresh.
class SyncStatusCubit extends Cubit<SyncStatus> {
  SyncStatusCubit(this._sync, this._watchLastSynced, this._connectivity)
    : super(const SyncStatus()) {
    _subs.add(
      _watchLastSynced().listen((t) => emit(state.copyWith(lastSyncedAt: t))),
    );
    _connectivity.isOnline.then(_setOnline);
    _subs.add(_connectivity.onChanged.listen(_setOnline));
  }

  final SyncSnapshot _sync;
  final WatchLastSynced _watchLastSynced;
  final ConnectivityMonitor _connectivity;
  final _subs = <StreamSubscription<dynamic>>[];

  void _setOnline(bool online) {
    final regained = online && !state.isOnline;
    emit(state.copyWith(isOnline: online));
    if (regained) refresh();
  }

  Future<void> refresh() async {
    if (state.isSyncing) return;
    emit(state.copyWith(isSyncing: true));
    final result = await _sync();
    emit(
      state.copyWith(
        isSyncing: false,
        failure: result is Err<DateTime> ? result.failure : null,
        clearFailure: result is Ok<DateTime>,
      ),
    );
  }

  @override
  Future<void> close() async {
    for (final s in _subs) {
      await s.cancel();
    }
    return super.close();
  }
}

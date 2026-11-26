import 'package:equatable/equatable.dart';

import '../../../../core/result/failure.dart';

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
    bool clearLastSynced = false,
    bool? isOnline,
    bool? isSyncing,
    Failure? failure,
    bool clearFailure = false,
  }) => SyncStatus(
    lastSyncedAt: clearLastSynced ? null : (lastSyncedAt ?? this.lastSyncedAt),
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

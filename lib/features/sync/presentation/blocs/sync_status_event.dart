import 'package:equatable/equatable.dart';

sealed class SyncStatusEvent extends Equatable {
  const SyncStatusEvent();
  @override
  List<Object?> get props => [];
}

class SyncStarted extends SyncStatusEvent {
  const SyncStarted();
}

class SyncRefreshRequested extends SyncStatusEvent {
  const SyncRefreshRequested();
}

class SyncConnectivityChanged extends SyncStatusEvent {
  const SyncConnectivityChanged(this.isOnline);
  final bool isOnline;
  @override
  List<Object?> get props => [isOnline];
}

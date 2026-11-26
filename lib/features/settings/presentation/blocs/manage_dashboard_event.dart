import 'package:equatable/equatable.dart';

sealed class ManageDashboardEvent extends Equatable {
  const ManageDashboardEvent();
  @override
  List<Object?> get props => [];
}

class ManageDashboardStarted extends ManageDashboardEvent {
  const ManageDashboardStarted();
}

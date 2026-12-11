import 'package:equatable/equatable.dart';

import 'add_member_state.dart';

sealed class AddMemberEvent extends Equatable {
  const AddMemberEvent();
  @override
  List<Object?> get props => [];
}

class AddMemberStarted extends AddMemberEvent {
  const AddMemberStarted(this.placeId);
  final String placeId;
  @override
  List<Object?> get props => [placeId];
}

class AddMemberSearchChanged extends AddMemberEvent {
  const AddMemberSearchChanged(this.query);
  final String query;
  @override
  List<Object?> get props => [query];
}

class AddMemberFilterChanged extends AddMemberEvent {
  const AddMemberFilterChanged(this.filter);
  final AddMemberFilter filter;
  @override
  List<Object?> get props => [filter];
}

class AddMemberUserToggled extends AddMemberEvent {
  const AddMemberUserToggled(this.userId);
  final String userId;
  @override
  List<Object?> get props => [userId];
}

class AddMemberGuardRoleToggled extends AddMemberEvent {
  const AddMemberGuardRoleToggled(this.asGuard);
  final bool asGuard;
  @override
  List<Object?> get props => [asGuard];
}

class AddMemberCoordinatorRoleToggled extends AddMemberEvent {
  const AddMemberCoordinatorRoleToggled(this.asCoordinator);
  final bool asCoordinator;
  @override
  List<Object?> get props => [asCoordinator];
}

class AddMemberSubmitted extends AddMemberEvent {
  const AddMemberSubmitted({required this.canAssignCoordinator});
  final bool canAssignCoordinator;
  @override
  List<Object?> get props => [canAssignCoordinator];
}

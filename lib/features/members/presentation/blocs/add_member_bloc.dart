import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/result/result.dart';
import '../../../../core/util/run_action.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/usecases/add_members.dart';
import '../../domain/usecases/watch_addable_users.dart';
import 'add_member_event.dart';
import 'add_member_state.dart';

class AddMemberBloc extends Bloc<AddMemberEvent, AddMemberState> {
  AddMemberBloc(this._watchAddableUsers, this._addMembers)
    : super(const AddMemberState()) {
    on<AddMemberStarted>(_onStarted);
    on<AddMemberSearchChanged>(_onSearchChanged);
    on<AddMemberUserToggled>(_onUserToggled);
    on<AddMemberGuardRoleToggled>(_onGuardToggled);
    on<AddMemberCoordinatorRoleToggled>(_onCoordinatorToggled);
    on<AddMemberSubmitted>(_onSubmitted);
  }

  final WatchAddableUsers _watchAddableUsers;
  final AddMembers _addMembers;

  Future<void> _onStarted(
    AddMemberStarted event,
    Emitter<AddMemberState> emit,
  ) {
    emit(state.copyWith(placeId: event.placeId));
    return emit.forEach<List<AppUser>>(
      _watchAddableUsers(event.placeId),
      onData: (users) => state.copyWith(loading: false, users: users),
    );
  }

  void _onSearchChanged(
    AddMemberSearchChanged event,
    Emitter<AddMemberState> emit,
  ) => emit(state.copyWith(query: event.query));

  void _onUserToggled(
    AddMemberUserToggled event,
    Emitter<AddMemberState> emit,
  ) {
    final next = {...state.selectedIds};
    if (!next.remove(event.userId)) {
      next.add(event.userId);
    }
    emit(state.copyWith(selectedIds: next));
  }

  void _onGuardToggled(
    AddMemberGuardRoleToggled event,
    Emitter<AddMemberState> emit,
  ) => emit(state.copyWith(asGuard: event.asGuard));

  void _onCoordinatorToggled(
    AddMemberCoordinatorRoleToggled event,
    Emitter<AddMemberState> emit,
  ) => emit(state.copyWith(asCoordinator: event.asCoordinator));

  Future<void> _onSubmitted(
    AddMemberSubmitted event,
    Emitter<AddMemberState> emit,
  ) async {
    if (state.busy) return;
    emit(state.copyWith(busy: true, clearError: true, done: false));
    final res = await _addMembers(
      placeId: state.placeId,
      userIds: state.selectedIds.toList(),
      asGuard: state.asGuard,
      asCoordinator: state.asCoordinator && event.canAssignCoordinator,
    );
    switch (res) {
      case Ok<void>():
        emit(state.copyWith(busy: false, done: true));
      case Err<void>(:final failure):
        emit(state.copyWith(busy: false, error: failureText(failure)));
    }
  }
}

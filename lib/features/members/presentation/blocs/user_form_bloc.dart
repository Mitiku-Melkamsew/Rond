import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/result/result.dart';
import '../../../../core/util/run_action.dart';
import '../../domain/usecases/add_members.dart';
import '../../domain/usecases/create_user.dart';
import '../../domain/usecases/update_user.dart';
import '../../domain/usecases/watch_addable_users.dart';
import 'user_form_event.dart';
import 'user_form_state.dart';

class UserFormBloc extends Bloc<UserFormEvent, UserFormState> {
  UserFormBloc(
    this._createUser,
    this._updateUser, {
    WatchAddableUsers? watchAddableUsers,
    AddMembers? addMembers,
  }) : _watchAddableUsers = watchAddableUsers,
       _addMembers = addMembers,
       super(const UserFormState()) {
    on<UserCreateSubmitted>(_onCreateSubmitted);
    on<UserEditSubmitted>(_onEditSubmitted);
  }

  final CreateUser _createUser;
  final UpdateUser _updateUser;
  final WatchAddableUsers? _watchAddableUsers;
  final AddMembers? _addMembers;

  Future<void> _onCreateSubmitted(
    UserCreateSubmitted event,
    Emitter<UserFormState> emit,
  ) async {
    if (state.busy) return;
    emit(const UserFormState(busy: true));
    final res = await _createUser(
      firstName: event.firstName,
      lastName: event.lastName,
      phone: event.phone,
      hasSmartphone: event.hasSmartphone,
      password: event.password,
      isGeneralAdmin: event.isGeneralAdmin,
    );
    switch (res) {
      case Ok<String>(:final value):
        final placeId = event.placeId;
        if (placeId == null) {
          emit(UserFormState(createdPassword: value));
          return;
        }
        final watchAddableUsers = _watchAddableUsers;
        final addMembers = _addMembers;
        if (watchAddableUsers == null || addMembers == null) {
          emit(
            UserFormState(
              createdPassword: value,
              error:
                  'User created, but could not be added to the selected place. Add them from the place members page.',
            ),
          );
          return;
        }
        final digits = event.phone.replaceAll(RegExp(r'\D'), '');
        final createdUser = (await watchAddableUsers(
          placeId,
        ).first).where((user) => user.phone == digits).firstOrNull;
        if (createdUser == null) {
          emit(
            UserFormState(
              createdPassword: value,
              error:
                  'User created, but could not be added to the selected place. Add them from the place members page.',
            ),
          );
          return;
        }
        final added = await addMembers(
          placeId: placeId,
          userIds: [createdUser.id],
          asGuard: true,
          asCoordinator: false,
        );
        switch (added) {
          case Ok<void>():
            emit(UserFormState(createdPassword: value));
          case Err<void>(:final failure):
            emit(
              UserFormState(
                createdPassword: value,
                error:
                    'User created, but could not be added to the selected place: ${failureText(failure)}',
              ),
            );
        }
      case Err<String>(:final failure):
        emit(UserFormState(error: failureText(failure)));
    }
  }

  Future<void> _onEditSubmitted(
    UserEditSubmitted event,
    Emitter<UserFormState> emit,
  ) async {
    if (state.busy) return;
    emit(const UserFormState(busy: true));
    final res = await _updateUser(
      userId: event.userId,
      firstName: event.firstName,
      lastName: event.lastName,
      phone: event.phone,
      hasSmartphone: event.hasSmartphone,
      isGeneralAdmin: event.isGeneralAdmin,
      isActive: event.isActive,
    );
    switch (res) {
      case Ok<void>():
        emit(const UserFormState(updated: true));
      case Err<void>(:final failure):
        emit(UserFormState(error: failureText(failure)));
    }
  }
}

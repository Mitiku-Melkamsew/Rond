import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/result/result.dart';
import '../../../../core/util/run_action.dart';
import '../../domain/usecases/create_user.dart';
import '../../domain/usecases/update_user.dart';
import 'user_form_event.dart';
import 'user_form_state.dart';

class UserFormBloc extends Bloc<UserFormEvent, UserFormState> {
  UserFormBloc(this._createUser, this._updateUser)
    : super(const UserFormState()) {
    on<UserCreateSubmitted>(_onCreateSubmitted);
    on<UserEditSubmitted>(_onEditSubmitted);
  }

  final CreateUser _createUser;
  final UpdateUser _updateUser;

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
        emit(UserFormState(createdPassword: value));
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

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/result/failure.dart';
import '../../../core/result/result.dart';
import '../../sync/domain/sync_usecases.dart';
import '../domain/auth_usecases.dart';

class LoginState extends Equatable {
  const LoginState({this.submitting = false, this.error});
  final bool submitting;
  final String? error;
  @override
  List<Object?> get props => [submitting, error];
}

/// AUTH-1: sign in, then download the first snapshot. AuthCubit then sees the user and the
/// router moves to the home screen.
class LoginCubit extends Cubit<LoginState> {
  LoginCubit(this._signIn, this._sync) : super(const LoginState());
  final SignIn _signIn;
  final SyncSnapshot _sync;

  String _message(Failure f) => switch (f) {
    OfflineFailure() => AppStrings.needOnlineFirstLogin,
    UnauthorizedFailure() => AppStrings.wrongCredentials,
    _ => f.message,
  };

  Future<void> submit(String phone, String password) async {
    if (state.submitting) return;
    if (phone.trim().isEmpty || password.isEmpty) {
      emit(const LoginState(error: AppStrings.wrongCredentials));
      return;
    }
    emit(const LoginState(submitting: true));
    final signedIn = await _signIn(phone: phone, password: password);
    if (signedIn is Err<void>) {
      emit(LoginState(error: _message(signedIn.failure)));
      return;
    }
    final synced = await _sync();
    if (synced is Err<DateTime>) {
      emit(LoginState(error: _message(synced.failure)));
      return;
    }
    emit(const LoginState());
  }
}

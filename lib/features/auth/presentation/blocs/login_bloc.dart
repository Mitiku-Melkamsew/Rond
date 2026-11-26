import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/l10n/app_strings.dart';
import '../../../../core/result/failure.dart';
import '../../../../core/result/result.dart';
import '../../../sync/domain/usecases/sync_snapshot.dart';
import '../../domain/usecases/sign_in.dart';
import '../../domain/usecases/sign_out.dart';
import 'login_event.dart';
import 'login_state.dart';

/// AUTH-1: sign in, then download the first snapshot. AuthBloc then sees the user
/// and GoRouter redirects to the role-appropriate landing page.
class LoginBloc extends Bloc<LoginEvent, LoginState> {
  LoginBloc(this._signIn, this._sync, this._signOut)
    : super(const LoginState()) {
    on<LoginSubmitted>(_onSubmitted);
  }

  final SignIn _signIn;
  final SyncSnapshot _sync;
  final SignOut _signOut;

  String _message(Failure f, {bool duringSync = false}) => switch (f) {
    OfflineFailure() => AppStrings.needOnlineFirstLogin,
    UnauthorizedFailure() =>
      duringSync
          ? 'Your account is inactive or has no profile. Contact your admin.'
          : AppStrings.wrongCredentials,
    _ => f.message,
  };

  Future<void> _onSubmitted(
    LoginSubmitted event,
    Emitter<LoginState> emit,
  ) async {
    if (state.submitting) return;
    if (event.phone.trim().isEmpty || event.password.isEmpty) {
      emit(const LoginState(error: AppStrings.wrongCredentials));
      return;
    }
    emit(const LoginState(submitting: true));
    final signedIn = await _signIn(
      phone: event.phone,
      password: event.password,
    );
    if (signedIn is Err<void>) {
      emit(LoginState(error: _message(signedIn.failure)));
      return;
    }
    final synced = await _sync();
    if (synced is Err<DateTime>) {
      await _signOut();
      emit(LoginState(error: _message(synced.failure, duringSync: true)));
      return;
    }
    emit(const LoginState());
  }
}

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/current_user.dart';
import '../../domain/usecases/sign_out.dart';
import '../../domain/usecases/watch_current_user.dart';
import 'auth_event.dart';
import 'auth_state.dart';

/// App-wide login state. Derived from the local snapshot, so it works offline (AUTH-2).
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc(this._watchCurrentUser, this._signOut) : super(const AuthUnknown()) {
    on<AuthSubscriptionRequested>(_onSubscribed);
    on<AuthLogoutRequested>(_onLogoutRequested);
    add(const AuthSubscriptionRequested());
  }

  final WatchCurrentUser _watchCurrentUser;
  final SignOut _signOut;

  Future<void> _onSubscribed(
    AuthSubscriptionRequested event,
    Emitter<AuthState> emit,
  ) => emit.forEach<CurrentUser?>(
    _watchCurrentUser(),
    onData: (u) => u == null ? const Unauthenticated() : Authenticated(u),
  );

  Future<void> _onLogoutRequested(
    AuthLogoutRequested event,
    Emitter<AuthState> emit,
  ) => _signOut();
}

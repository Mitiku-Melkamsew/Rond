import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/util/combine_latest.dart';
import '../../domain/entities/current_user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/usecases/sign_out.dart';
import '../../domain/usecases/watch_current_user.dart';
import 'auth_event.dart';
import 'auth_state.dart';

/// App-wide login state. Derived from the local snapshot, so it works offline (AUTH-2).
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc(this._watchCurrentUser, this._signOut, [this._repo])
    : super(const AuthUnknown()) {
    on<AuthSubscriptionRequested>(_onSubscribed);
    on<AuthLogoutRequested>(_onLogoutRequested);
    on<AuthSessionEndedAcknowledged>(_onSessionEndedAck);
    add(const AuthSubscriptionRequested());
  }

  final WatchCurrentUser _watchCurrentUser;
  final SignOut _signOut;
  final AuthRepository? _repo;

  Future<void> _onSubscribed(
    AuthSubscriptionRequested event,
    Emitter<AuthState> emit,
  ) {
    final repo = _repo;
    if (repo == null) {
      return emit.forEach<CurrentUser?>(
        _watchCurrentUser(),
        onData: (u) => u == null ? const Unauthenticated() : Authenticated(u),
      );
    }
    return emit.forEach<AuthState>(
      combineLatest<AuthState>(
        [_watchCurrentUser(), repo.watchSessionEnded()],
        (v) {
          final u = v[0] as CurrentUser?;
          final ended = v[1] as bool;
          if (u != null) return Authenticated(u);
          return Unauthenticated(sessionEnded: ended);
        },
      ),
      onData: (s) => s,
    );
  }

  Future<void> _onLogoutRequested(
    AuthLogoutRequested event,
    Emitter<AuthState> emit,
  ) => _signOut();

  Future<void> _onSessionEndedAck(
    AuthSessionEndedAcknowledged event,
    Emitter<AuthState> emit,
  ) async {
    await _repo?.acknowledgeSessionEnded();
    emit(const Unauthenticated(sessionEnded: false));
  }
}

import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/auth_usecases.dart';
import '../domain/current_user.dart';

sealed class AuthState extends Equatable {
  const AuthState();
  @override
  List<Object?> get props => [];
}

class AuthUnknown extends AuthState {
  const AuthUnknown();
}

class Unauthenticated extends AuthState {
  const Unauthenticated();
}

class Authenticated extends AuthState {
  const Authenticated(this.user);
  final CurrentUser user;
  @override
  List<Object?> get props => [user];
}

/// App-wide login state. Derived from the local snapshot, so it works offline (AUTH-2).
class AuthCubit extends Cubit<AuthState> {
  AuthCubit(WatchCurrentUser watchCurrentUser, this._signOut)
    : super(const AuthUnknown()) {
    _sub = watchCurrentUser().listen(
      (u) => emit(u == null ? const Unauthenticated() : Authenticated(u)),
    );
  }

  final SignOut _signOut;
  late final StreamSubscription<CurrentUser?> _sub;

  Future<void> logout() => _signOut();

  @override
  Future<void> close() async {
    await _sub.cancel();
    return super.close();
  }
}

import 'package:equatable/equatable.dart';

import '../../domain/entities/current_user.dart';

sealed class AuthState extends Equatable {
  const AuthState();
  @override
  List<Object?> get props => [];
}

class AuthUnknown extends AuthState {
  const AuthUnknown();
}

class Unauthenticated extends AuthState {
  const Unauthenticated({this.sessionEnded = false});
  final bool sessionEnded;
  @override
  List<Object?> get props => [sessionEnded];
}

class Authenticated extends AuthState {
  const Authenticated(this.user);
  final CurrentUser user;
  @override
  List<Object?> get props => [user];
}

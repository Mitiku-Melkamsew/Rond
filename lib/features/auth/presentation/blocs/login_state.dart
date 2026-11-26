import 'package:equatable/equatable.dart';

class LoginState extends Equatable {
  const LoginState({this.submitting = false, this.error});
  final bool submitting;
  final String? error;
  @override
  List<Object?> get props => [submitting, error];
}

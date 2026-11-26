import 'package:equatable/equatable.dart';

class UserFormState extends Equatable {
  const UserFormState({
    this.busy = false,
    this.error,
    this.createdPassword,
    this.updated = false,
  });

  final bool busy;
  final String? error;
  final String? createdPassword;
  final bool updated;

  @override
  List<Object?> get props => [busy, error, createdPassword, updated];
}

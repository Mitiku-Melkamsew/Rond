import 'package:equatable/equatable.dart';

sealed class UserFormEvent extends Equatable {
  const UserFormEvent();
  @override
  List<Object?> get props => [];
}

class UserCreateSubmitted extends UserFormEvent {
  const UserCreateSubmitted({
    required this.firstName,
    required this.lastName,
    required this.phone,
    required this.hasSmartphone,
    this.password,
    required this.isGeneralAdmin,
    this.placeId,
  });

  final String firstName;
  final String lastName;
  final String phone;
  final bool hasSmartphone;
  final String? password;
  final bool isGeneralAdmin;
  final String? placeId;

  @override
  List<Object?> get props => [
    firstName,
    lastName,
    phone,
    hasSmartphone,
    password,
    isGeneralAdmin,
    placeId,
  ];
}

class UserEditSubmitted extends UserFormEvent {
  const UserEditSubmitted({
    required this.userId,
    required this.firstName,
    required this.lastName,
    required this.phone,
    required this.hasSmartphone,
    required this.isGeneralAdmin,
    required this.isActive,
  });

  final String userId;
  final String firstName;
  final String lastName;
  final String phone;
  final bool hasSmartphone;
  final bool isGeneralAdmin;
  final bool isActive;

  @override
  List<Object?> get props => [
    userId,
    firstName,
    lastName,
    phone,
    hasSmartphone,
    isGeneralAdmin,
    isActive,
  ];
}

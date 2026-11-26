import 'package:equatable/equatable.dart';

import '../../../../core/text/name_casing.dart';

class AppUser extends Equatable {
  const AppUser({
    required this.id,
    this.firstName = '',
    this.lastName = '',
    required this.name,
    required this.phone,
    required this.isGeneralAdmin,
    required this.hasSmartphone,
    required this.isActive,
  });

  final String id;
  final String firstName;
  final String lastName;
  final String name;
  final String phone;
  final bool isGeneralAdmin;
  final bool hasSmartphone;
  final bool isActive;

  String get resolvedFirstName => firstName.trim().isNotEmpty
      ? firstName
      : NameCasing.splitName(name).firstName;

  String get resolvedLastName =>
      lastName.trim().isNotEmpty || firstName.trim().isNotEmpty
      ? lastName
      : NameCasing.splitName(name).lastName;

  String get displayName {
    final full = NameCasing.joinForDb(resolvedFirstName, resolvedLastName);
    return NameCasing.titleCase(full.isNotEmpty ? full : name);
  }

  @override
  List<Object?> get props => [
    id,
    firstName,
    lastName,
    name,
    phone,
    isGeneralAdmin,
    hasSmartphone,
    isActive,
  ];
}

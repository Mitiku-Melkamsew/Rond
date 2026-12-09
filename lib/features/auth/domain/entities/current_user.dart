import 'package:equatable/equatable.dart';

import '../../../../core/text/name_casing.dart';

class CurrentUser extends Equatable {
  const CurrentUser({
    required this.id,
    this.firstName = '',
    this.lastName = '',
    required this.name,
    required this.phone,
    required this.isGeneralAdmin,
    required this.coordinatorPlaceIds,
    this.hasSmartphone = true,
    this.unavailableUntil,
    this.unavailableReason,
  });

  final String id;
  final String firstName;
  final String lastName;
  final String name;
  final String phone;
  final bool isGeneralAdmin;
  final Set<String> coordinatorPlaceIds;
  final bool hasSmartphone;
  final DateTime? unavailableUntil;
  final String? unavailableReason;

  bool isUnavailableAt(DateTime now) =>
      unavailableUntil != null && unavailableUntil!.isAfter(now);

  String get resolvedFirstName => firstName.trim().isNotEmpty
      ? firstName
      : NameCasing.splitName(name).firstName;

  String get resolvedLastName =>
      lastName.trim().isNotEmpty || firstName.trim().isNotEmpty
      ? lastName
      : NameCasing.splitName(name).lastName;

  String get displayName {
    final full = NameCasing.joinForDb(firstName, lastName);
    return NameCasing.titleCase(full.isNotEmpty ? full : name);
  }

  bool get canManageAnything =>
      isGeneralAdmin || coordinatorPlaceIds.isNotEmpty;

  bool canManagePlace(String placeId) =>
      isGeneralAdmin || coordinatorPlaceIds.contains(placeId);

  @override
  List<Object?> get props => [
    id,
    firstName,
    lastName,
    name,
    phone,
    isGeneralAdmin,
    coordinatorPlaceIds,
    hasSmartphone,
    unavailableUntil,
    unavailableReason,
  ];
}

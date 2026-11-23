import 'package:equatable/equatable.dart';

class CurrentUser extends Equatable {
  const CurrentUser({
    required this.id,
    required this.name,
    required this.phone,
    required this.isGeneralAdmin,
    required this.coordinatorPlaceIds,
  });
  final String id;
  final String name;
  final String phone;
  final bool isGeneralAdmin;
  final Set<String> coordinatorPlaceIds;

  bool get canManageAnything =>
      isGeneralAdmin || coordinatorPlaceIds.isNotEmpty;

  @override
  List<Object?> get props => [
    id,
    name,
    phone,
    isGeneralAdmin,
    coordinatorPlaceIds,
  ];
}

import 'package:equatable/equatable.dart';

class AppUser extends Equatable {
  const AppUser({
    required this.id,
    required this.name,
    required this.phone,
    required this.isGeneralAdmin,
    required this.hasSmartphone,
    required this.isActive,
  });
  final String id;
  final String name;
  final String phone;
  final bool isGeneralAdmin;
  final bool hasSmartphone;
  final bool isActive;

  @override
  List<Object?> get props => [
    id,
    name,
    phone,
    isGeneralAdmin,
    hasSmartphone,
    isActive,
  ];
}

class Membership extends Equatable {
  const Membership({
    required this.id,
    required this.placeId,
    required this.userId,
    required this.isCoordinator,
    required this.isGuard,
    this.rotationOrder,
    this.fixedSlotId,
  });
  final String id;
  final String placeId;
  final String userId;
  final bool isCoordinator;
  final bool isGuard;
  final int? rotationOrder;
  final String? fixedSlotId;

  @override
  List<Object?> get props => [
    id,
    placeId,
    userId,
    isCoordinator,
    isGuard,
    rotationOrder,
    fixedSlotId,
  ];
}

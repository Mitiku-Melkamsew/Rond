import 'package:equatable/equatable.dart';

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

  Membership copyWithValues({
    bool? isGuard,
    bool? isCoordinator,
    int? rotationOrder,
    bool clearRotationOrder = false,
    String? fixedSlotId,
    bool clearFixedSlotId = false,
  }) => Membership(
    id: id,
    placeId: placeId,
    userId: userId,
    isCoordinator: isCoordinator ?? this.isCoordinator,
    isGuard: isGuard ?? this.isGuard,
    rotationOrder: clearRotationOrder
        ? null
        : (rotationOrder ?? this.rotationOrder),
    fixedSlotId: clearFixedSlotId ? null : (fixedSlotId ?? this.fixedSlotId),
  );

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

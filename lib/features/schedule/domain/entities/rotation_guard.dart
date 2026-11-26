import 'package:equatable/equatable.dart';

class RotationGuard extends Equatable {
  const RotationGuard({
    required this.userId,
    this.rotationOrder,
    this.fixedSlotId,
  });

  final String userId;
  final int? rotationOrder; // rotating guards only
  final String? fixedSlotId; // fixed guards only

  @override
  List<Object?> get props => [userId, rotationOrder, fixedSlotId];
}

class SlotNight extends Equatable {
  const SlotNight(this.slotId, this.nightDate);

  final String slotId;
  final DateTime nightDate; // UTC midnight of the night's calendar date

  @override
  List<Object?> get props => [slotId, nightDate];
}

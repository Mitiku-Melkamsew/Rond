import 'package:equatable/equatable.dart';

import '../../../places/domain/entities/slot.dart';
import '../../domain/entities/night_rotation_planner.dart';

sealed class RotationSetupEvent extends Equatable {
  const RotationSetupEvent();
  @override
  List<Object?> get props => [];
}

class RotationSetupStarted extends RotationSetupEvent {
  const RotationSetupStarted(this.placeId);
  final String placeId;
  @override
  List<Object?> get props => [placeId];
}

class RotationSetupSlotSaved extends RotationSetupEvent {
  const RotationSetupSlotSaved({
    this.existing,
    required this.startTime,
    required this.startDayOffset,
    required this.durationMinutes,
  });

  final Slot? existing;
  final Duration startTime;
  final int startDayOffset;
  final int durationMinutes;

  @override
  List<Object?> get props => [
    existing,
    startTime,
    startDayOffset,
    durationMinutes,
  ];
}

class RotationSetupSlotDeleted extends RotationSetupEvent {
  const RotationSetupSlotDeleted(this.slotId);
  final String slotId;
  @override
  List<Object?> get props => [slotId];
}

class RotationSetupSlotsReordered extends RotationSetupEvent {
  const RotationSetupSlotsReordered(this.slotIds);
  final List<String> slotIds;
  @override
  List<Object?> get props => [slotIds];
}

class RotationSetupGuardAssigned extends RotationSetupEvent {
  const RotationSetupGuardAssigned({
    required this.userId,
    required this.slotId,
    required this.isFixed,
  });

  final String userId;
  final String slotId;
  final bool isFixed;

  @override
  List<Object?> get props => [userId, slotId, isFixed];
}

class RotationSetupGuardFixedToggled extends RotationSetupEvent {
  const RotationSetupGuardFixedToggled(this.userId);
  final String userId;
  @override
  List<Object?> get props => [userId];
}

class RotationSetupGuardUnassigned extends RotationSetupEvent {
  const RotationSetupGuardUnassigned(this.userId);
  final String userId;
  @override
  List<Object?> get props => [userId];
}

class RotationSetupGenerateRequested extends RotationSetupEvent {
  const RotationSetupGenerateRequested();
}

class RotationSetupNavigationCleared extends RotationSetupEvent {
  const RotationSetupNavigationCleared();
}

class RotationSetupSlotsApplied extends RotationSetupEvent {
  const RotationSetupSlotsApplied(this.drafts);
  final List<NightShiftDraft> drafts;
  @override
  List<Object?> get props => [drafts];
}

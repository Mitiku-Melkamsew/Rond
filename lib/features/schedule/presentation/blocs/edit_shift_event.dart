import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart' show TimeOfDay;

sealed class EditShiftEvent extends Equatable {
  const EditShiftEvent();
  @override
  List<Object?> get props => [];
}

class EditShiftStarted extends EditShiftEvent {
  const EditShiftStarted(this.shiftId);
  final String shiftId;
  @override
  List<Object?> get props => [shiftId];
}

class EditShiftStartPicked extends EditShiftEvent {
  const EditShiftStartPicked(this.timeOfDay);
  final TimeOfDay timeOfDay;
  @override
  List<Object?> get props => [timeOfDay];
}

class EditShiftEndPicked extends EditShiftEvent {
  const EditShiftEndPicked(this.timeOfDay);
  final TimeOfDay timeOfDay;
  @override
  List<Object?> get props => [timeOfDay];
}

class EditShiftGuardAdded extends EditShiftEvent {
  const EditShiftGuardAdded(this.guardId);
  final String guardId;
  @override
  List<Object?> get props => [guardId];
}

class EditShiftGuardRemoved extends EditShiftEvent {
  const EditShiftGuardRemoved(this.guardId);
  final String guardId;
  @override
  List<Object?> get props => [guardId];
}

class EditShiftSaved extends EditShiftEvent {
  const EditShiftSaved();
}

class EditShiftDeleted extends EditShiftEvent {
  const EditShiftDeleted();
}

class EditShiftQuickReplaced extends EditShiftEvent {
  const EditShiftQuickReplaced({this.removeGuardId, this.addGuardId});
  final String? removeGuardId;
  final String? addGuardId;
  @override
  List<Object?> get props => [removeGuardId, addGuardId];
}

class EditShiftGuardsRestored extends EditShiftEvent {
  const EditShiftGuardsRestored(this.guardIds);
  final List<String> guardIds;
  @override
  List<Object?> get props => [guardIds];
}

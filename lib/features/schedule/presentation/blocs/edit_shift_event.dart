import 'package:equatable/equatable.dart';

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

class EditShiftSaved extends EditShiftEvent {
  const EditShiftSaved();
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

import 'package:equatable/equatable.dart';

sealed class PlacesEvent extends Equatable {
  const PlacesEvent();
  @override
  List<Object?> get props => [];
}

class PlacesStarted extends PlacesEvent {
  const PlacesStarted();
}

/// ALM-4: turn the global alarm switch on, and optionally re-enable one shift.
class PlacesAlarmTurnedOn extends PlacesEvent {
  const PlacesAlarmTurnedOn({this.shiftId});
  final String? shiftId;
  @override
  List<Object?> get props => [shiftId];
}

class PlacesAlarmReadinessChecked extends PlacesEvent {
  const PlacesAlarmReadinessChecked();
}

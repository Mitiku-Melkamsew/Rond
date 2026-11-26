import 'package:equatable/equatable.dart';

sealed class AddGuardEvent extends Equatable {
  const AddGuardEvent();
  @override
  List<Object?> get props => [];
}

class AddGuardStarted extends AddGuardEvent {
  const AddGuardStarted(this.placeId);
  final String placeId;
  @override
  List<Object?> get props => [placeId];
}

class AddGuardSourceChanged extends AddGuardEvent {
  const AddGuardSourceChanged(this.others);
  final bool others;
  @override
  List<Object?> get props => [others];
}

class AddGuardQueryChanged extends AddGuardEvent {
  const AddGuardQueryChanged(this.query);
  final String query;
  @override
  List<Object?> get props => [query];
}

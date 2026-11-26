import 'package:equatable/equatable.dart';

sealed class ManagePlaceEvent extends Equatable {
  const ManagePlaceEvent();
  @override
  List<Object?> get props => [];
}

class ManagePlaceStarted extends ManagePlaceEvent {
  const ManagePlaceStarted(this.placeId);
  final String placeId;
  @override
  List<Object?> get props => [placeId];
}

class ManagePlaceRenamed extends ManagePlaceEvent {
  const ManagePlaceRenamed({required this.placeId, required this.name});
  final String placeId;
  final String name;
  @override
  List<Object?> get props => [placeId, name];
}

class ManagePlaceDeleted extends ManagePlaceEvent {
  const ManagePlaceDeleted(this.placeId);
  final String placeId;
  @override
  List<Object?> get props => [placeId];
}

class ManagePlaceFeedbackCleared extends ManagePlaceEvent {
  const ManagePlaceFeedbackCleared();
}

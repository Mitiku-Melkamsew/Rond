import 'package:equatable/equatable.dart';

sealed class AdminPlacesEvent extends Equatable {
  const AdminPlacesEvent();
  @override
  List<Object?> get props => [];
}

class AdminPlacesStarted extends AdminPlacesEvent {
  const AdminPlacesStarted();
}

class AdminPlaceRenamed extends AdminPlacesEvent {
  const AdminPlaceRenamed({required this.id, required this.name});
  final String id;
  final String name;
  @override
  List<Object?> get props => [id, name];
}

class AdminPlaceDeleted extends AdminPlacesEvent {
  const AdminPlaceDeleted(this.id);
  final String id;
  @override
  List<Object?> get props => [id];
}

class AdminPlacesFeedbackCleared extends AdminPlacesEvent {
  const AdminPlacesFeedbackCleared();
}

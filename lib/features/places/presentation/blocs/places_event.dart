import 'package:equatable/equatable.dart';

sealed class PlacesEvent extends Equatable {
  const PlacesEvent();
  @override
  List<Object?> get props => [];
}

class PlacesStarted extends PlacesEvent {
  const PlacesStarted();
}

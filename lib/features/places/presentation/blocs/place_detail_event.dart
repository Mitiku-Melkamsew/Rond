import 'package:equatable/equatable.dart';

sealed class PlaceDetailEvent extends Equatable {
  const PlaceDetailEvent();
  @override
  List<Object?> get props => [];
}

class PlaceDetailStarted extends PlaceDetailEvent {
  const PlaceDetailStarted(this.placeId);
  final String placeId;
  @override
  List<Object?> get props => [placeId];
}

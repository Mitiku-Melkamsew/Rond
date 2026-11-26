import 'package:equatable/equatable.dart';

sealed class PlaceFormEvent extends Equatable {
  const PlaceFormEvent();
  @override
  List<Object?> get props => [];
}

class PlaceFormSubmitted extends PlaceFormEvent {
  const PlaceFormSubmitted({
    required this.name,
    required this.firstSlotStart,
    required this.firstSlotDayOffset,
    required this.firstSlotMinutes,
  });

  final String name;
  final Duration firstSlotStart;
  final int firstSlotDayOffset;
  final int firstSlotMinutes;

  @override
  List<Object?> get props => [
    name,
    firstSlotStart,
    firstSlotDayOffset,
    firstSlotMinutes,
  ];
}

import 'package:equatable/equatable.dart';

class PlaceFormState extends Equatable {
  const PlaceFormState({this.busy = false, this.error, this.createdPlaceId});

  final bool busy;
  final String? error;
  final String? createdPlaceId;

  @override
  List<Object?> get props => [busy, error, createdPlaceId];
}

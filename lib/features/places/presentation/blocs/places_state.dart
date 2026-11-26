import 'package:equatable/equatable.dart';

import '../../domain/entities/guard_home_data.dart';
import '../../domain/entities/place_duty.dart';

class PlacesState extends Equatable {
  const PlacesState({
    this.loading = true,
    this.places = const [],
    this.guardHome,
  });

  final bool loading;
  final List<PlaceDuty> places;
  final GuardHomeData? guardHome;

  PlacesState copyWith({
    bool? loading,
    List<PlaceDuty>? places,
    GuardHomeData? guardHome,
  }) => PlacesState(
    loading: loading ?? this.loading,
    places: places ?? this.places,
    guardHome: guardHome ?? this.guardHome,
  );

  @override
  List<Object?> get props => [loading, places, guardHome];
}

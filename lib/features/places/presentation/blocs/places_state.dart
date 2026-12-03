import 'package:equatable/equatable.dart';

import '../../domain/entities/guard_home_data.dart';
import '../../domain/entities/place_duty.dart';

class PlacesState extends Equatable {
  const PlacesState({
    this.loading = true,
    this.places = const [],
    this.guardHome,
    this.alarmSetupIncomplete = false,
  });

  final bool loading;
  final List<PlaceDuty> places;
  final GuardHomeData? guardHome;
  final bool alarmSetupIncomplete;

  PlacesState copyWith({
    bool? loading,
    List<PlaceDuty>? places,
    GuardHomeData? guardHome,
    bool? alarmSetupIncomplete,
  }) => PlacesState(
    loading: loading ?? this.loading,
    places: places ?? this.places,
    guardHome: guardHome ?? this.guardHome,
    alarmSetupIncomplete: alarmSetupIncomplete ?? this.alarmSetupIncomplete,
  );

  @override
  List<Object?> get props => [loading, places, guardHome, alarmSetupIncomplete];
}

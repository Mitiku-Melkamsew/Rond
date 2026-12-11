import 'package:equatable/equatable.dart';

import '../../../sync/domain/entities/shift_change.dart';
import '../../domain/entities/guard_home_data.dart';
import '../../domain/entities/place_duty.dart';

class PlacesState extends Equatable {
  const PlacesState({
    this.loading = true,
    this.places = const [],
    this.guardHome,
    this.alarmSetupIncomplete = false,
    this.shiftChanges = const [],
  });

  final bool loading;
  final List<PlaceDuty> places;
  final GuardHomeData? guardHome;
  final bool alarmSetupIncomplete;
  final List<ShiftChange> shiftChanges;

  List<ShiftChange> get unseenChanges =>
      shiftChanges.where((c) => !c.seen && c.forMe).toList();

  PlacesState copyWith({
    bool? loading,
    List<PlaceDuty>? places,
    GuardHomeData? guardHome,
    bool? alarmSetupIncomplete,
    List<ShiftChange>? shiftChanges,
  }) => PlacesState(
    loading: loading ?? this.loading,
    places: places ?? this.places,
    guardHome: guardHome ?? this.guardHome,
    alarmSetupIncomplete: alarmSetupIncomplete ?? this.alarmSetupIncomplete,
    shiftChanges: shiftChanges ?? this.shiftChanges,
  );

  @override
  List<Object?> get props => [
    loading,
    places,
    guardHome,
    alarmSetupIncomplete,
    shiftChanges,
  ];
}

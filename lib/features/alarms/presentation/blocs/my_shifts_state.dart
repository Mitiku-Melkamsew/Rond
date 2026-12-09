import 'package:equatable/equatable.dart';

import '../../../members/domain/entities/app_user.dart';
import '../../../sync/domain/entities/shift_change.dart';
import '../../domain/entities/alarm_settings_data.dart';
import '../../domain/entities/my_shift.dart';

class MyShiftsState extends Equatable {
  const MyShiftsState({
    this.loading = true,
    this.shifts = const [],
    this.settings,
    this.alarmSetupIncomplete = false,
    this.shiftChanges = const [],
    this.coordinator,
  });

  final bool loading;
  final List<MyShift> shifts;
  final AlarmSettingsData? settings;
  final bool alarmSetupIncomplete;
  final List<ShiftChange> shiftChanges;
  final AppUser? coordinator;

  MyShiftsState copyWith({
    bool? loading,
    List<MyShift>? shifts,
    AlarmSettingsData? settings,
    bool? alarmSetupIncomplete,
    List<ShiftChange>? shiftChanges,
    AppUser? coordinator,
  }) => MyShiftsState(
    loading: loading ?? this.loading,
    shifts: shifts ?? this.shifts,
    settings: settings ?? this.settings,
    alarmSetupIncomplete: alarmSetupIncomplete ?? this.alarmSetupIncomplete,
    shiftChanges: shiftChanges ?? this.shiftChanges,
    coordinator: coordinator ?? this.coordinator,
  );

  @override
  List<Object?> get props => [
    loading,
    shifts,
    settings,
    alarmSetupIncomplete,
    shiftChanges,
    coordinator,
  ];
}

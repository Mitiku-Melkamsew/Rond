import 'package:equatable/equatable.dart';

import '../../domain/entities/alarm_settings_data.dart';
import '../../domain/entities/my_shift.dart';
import '../../domain/entities/offline_alarm_override.dart';

class MyShiftsState extends Equatable {
  const MyShiftsState({
    this.loading = true,
    this.shifts = const [],
    this.settings,
    this.overrides = const [],
    this.alarmSetupIncomplete = false,
  });

  final bool loading;
  final List<MyShift> shifts;
  final AlarmSettingsData? settings;
  final List<OfflineAlarmOverride> overrides;
  final bool alarmSetupIncomplete;

  MyShiftsState copyWith({
    bool? loading,
    List<MyShift>? shifts,
    AlarmSettingsData? settings,
    List<OfflineAlarmOverride>? overrides,
    bool? alarmSetupIncomplete,
  }) => MyShiftsState(
    loading: loading ?? this.loading,
    shifts: shifts ?? this.shifts,
    settings: settings ?? this.settings,
    overrides: overrides ?? this.overrides,
    alarmSetupIncomplete: alarmSetupIncomplete ?? this.alarmSetupIncomplete,
  );

  @override
  List<Object?> get props => [
    loading,
    shifts,
    settings,
    overrides,
    alarmSetupIncomplete,
  ];
}

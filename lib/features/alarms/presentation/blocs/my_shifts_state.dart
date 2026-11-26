import 'package:equatable/equatable.dart';

import '../../domain/entities/alarm_settings_data.dart';
import '../../domain/entities/my_shift.dart';

class MyShiftsState extends Equatable {
  const MyShiftsState({
    this.loading = true,
    this.shifts = const [],
    this.settings,
  });

  final bool loading;
  final List<MyShift> shifts;
  final AlarmSettingsData? settings;

  MyShiftsState copyWith({
    bool? loading,
    List<MyShift>? shifts,
    AlarmSettingsData? settings,
  }) => MyShiftsState(
    loading: loading ?? this.loading,
    shifts: shifts ?? this.shifts,
    settings: settings ?? this.settings,
  );

  @override
  List<Object?> get props => [loading, shifts, settings];
}

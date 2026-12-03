import 'package:equatable/equatable.dart';

import '../../../../core/theme/app_theme_preference.dart';

/// Local to this phone, never synced (ALM-4).
class AlarmSettingsData extends Equatable {
  const AlarmSettingsData({
    this.enabled = true,
    this.leadMinutes = 10,
    this.disabledShiftIds = const {},
    this.useEthiopianClock = true,
    this.useEthiopianCalendar = true,
    this.themeMode = AppThemePreference.system,
  });

  final bool enabled;
  final int leadMinutes;
  final Set<String> disabledShiftIds;
  final bool useEthiopianClock;
  final bool useEthiopianCalendar;
  final AppThemePreference themeMode;

  AlarmSettingsData copyWith({
    bool? enabled,
    int? leadMinutes,
    Set<String>? disabledShiftIds,
    bool? useEthiopianClock,
    bool? useEthiopianCalendar,
    AppThemePreference? themeMode,
  }) => AlarmSettingsData(
    enabled: enabled ?? this.enabled,
    leadMinutes: leadMinutes ?? this.leadMinutes,
    disabledShiftIds: disabledShiftIds ?? this.disabledShiftIds,
    useEthiopianClock: useEthiopianClock ?? this.useEthiopianClock,
    useEthiopianCalendar: useEthiopianCalendar ?? this.useEthiopianCalendar,
    themeMode: themeMode ?? this.themeMode,
  );

  @override
  List<Object?> get props => [
    enabled,
    leadMinutes,
    disabledShiftIds,
    useEthiopianClock,
    useEthiopianCalendar,
    themeMode,
  ];
}

import 'package:equatable/equatable.dart';

import '../../../../core/theme/app_theme_preference.dart';

/// Built-in ringtone presets shown in [RingtonePage].
class RingtonePreset {
  const RingtonePreset(this.key, this.name);
  final String key;
  final String name;

  static const List<RingtonePreset> builtIn = [
    RingtonePreset('beacon', 'Beacon'),
    RingtonePreset('classic_bell', 'Classic bell'),
    RingtonePreset('siren', 'Siren'),
    RingtonePreset('gentle_rise', 'Gentle rise'),
    RingtonePreset('loud_horn', 'Loud horn'),
  ];
}

/// Local to this phone, never synced (ALM-4).
class AlarmSettingsData extends Equatable {
  const AlarmSettingsData({
    this.enabled = true,
    this.leadMinutes = 10,
    this.disabledShiftIds = const {},
    this.useEthiopianClock = true,
    this.useEthiopianCalendar = true,
    this.themeMode = AppThemePreference.system,
    this.snoozeMinutes = 5,
    this.ringtoneKey = 'beacon',
    this.ringtoneName = 'Beacon',
    this.ringtoneUri,
  });

  final bool enabled;
  final int leadMinutes;
  final Set<String> disabledShiftIds;
  final bool useEthiopianClock;
  final bool useEthiopianCalendar;
  final AppThemePreference themeMode;
  final int snoozeMinutes;
  final String ringtoneKey;
  final String ringtoneName;
  final String? ringtoneUri;

  AlarmSettingsData copyWith({
    bool? enabled,
    int? leadMinutes,
    Set<String>? disabledShiftIds,
    bool? useEthiopianClock,
    bool? useEthiopianCalendar,
    AppThemePreference? themeMode,
    int? snoozeMinutes,
    String? ringtoneKey,
    String? ringtoneName,
    String? ringtoneUri,
    bool clearRingtoneUri = false,
  }) => AlarmSettingsData(
    enabled: enabled ?? this.enabled,
    leadMinutes: leadMinutes ?? this.leadMinutes,
    disabledShiftIds: disabledShiftIds ?? this.disabledShiftIds,
    useEthiopianClock: useEthiopianClock ?? this.useEthiopianClock,
    useEthiopianCalendar: useEthiopianCalendar ?? this.useEthiopianCalendar,
    themeMode: themeMode ?? this.themeMode,
    snoozeMinutes: snoozeMinutes ?? this.snoozeMinutes,
    ringtoneKey: ringtoneKey ?? this.ringtoneKey,
    ringtoneName: ringtoneName ?? this.ringtoneName,
    ringtoneUri: clearRingtoneUri ? null : (ringtoneUri ?? this.ringtoneUri),
  );

  @override
  List<Object?> get props => [
    enabled,
    leadMinutes,
    disabledShiftIds,
    useEthiopianClock,
    useEthiopianCalendar,
    themeMode,
    snoozeMinutes,
    ringtoneKey,
    ringtoneName,
    ringtoneUri,
  ];
}

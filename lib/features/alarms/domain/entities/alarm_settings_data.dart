import 'package:equatable/equatable.dart';

/// Local to this phone, never synced (ALM-4).
class AlarmSettingsData extends Equatable {
  const AlarmSettingsData({
    this.enabled = true,
    this.leadMinutes = 10,
    this.disabledShiftIds = const {},
    this.useEthiopianClock = true,
    this.useEthiopianCalendar = true,
  });

  final bool enabled;
  final int leadMinutes;
  final Set<String> disabledShiftIds;
  final bool useEthiopianClock;
  final bool useEthiopianCalendar;

  AlarmSettingsData copyWith({
    bool? enabled,
    int? leadMinutes,
    Set<String>? disabledShiftIds,
    bool? useEthiopianClock,
    bool? useEthiopianCalendar,
  }) => AlarmSettingsData(
    enabled: enabled ?? this.enabled,
    leadMinutes: leadMinutes ?? this.leadMinutes,
    disabledShiftIds: disabledShiftIds ?? this.disabledShiftIds,
    useEthiopianClock: useEthiopianClock ?? this.useEthiopianClock,
    useEthiopianCalendar: useEthiopianCalendar ?? this.useEthiopianCalendar,
  );

  @override
  List<Object?> get props => [
    enabled,
    leadMinutes,
    disabledShiftIds,
    useEthiopianClock,
    useEthiopianCalendar,
  ];
}

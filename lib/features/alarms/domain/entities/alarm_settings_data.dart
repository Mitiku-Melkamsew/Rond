import 'package:equatable/equatable.dart';

/// Local to this phone, never synced (ALM-4).
class AlarmSettingsData extends Equatable {
  const AlarmSettingsData({
    this.enabled = true,
    this.leadMinutes = 10,
    this.disabledShiftIds = const {},
  });

  final bool enabled;
  final int leadMinutes;
  final Set<String> disabledShiftIds;

  AlarmSettingsData copyWith({
    bool? enabled,
    int? leadMinutes,
    Set<String>? disabledShiftIds,
  }) => AlarmSettingsData(
    enabled: enabled ?? this.enabled,
    leadMinutes: leadMinutes ?? this.leadMinutes,
    disabledShiftIds: disabledShiftIds ?? this.disabledShiftIds,
  );

  @override
  List<Object?> get props => [enabled, leadMinutes, disabledShiftIds];
}

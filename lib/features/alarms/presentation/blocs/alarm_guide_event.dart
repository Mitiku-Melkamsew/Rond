import 'package:equatable/equatable.dart';

sealed class AlarmGuideEvent extends Equatable {
  const AlarmGuideEvent();
  @override
  List<Object?> get props => [];
}

class AlarmGuideRefreshed extends AlarmGuideEvent {
  const AlarmGuideRefreshed();
}

class AlarmGuideExactAlarmRequested extends AlarmGuideEvent {
  const AlarmGuideExactAlarmRequested();
}

class AlarmGuideNotificationsRequested extends AlarmGuideEvent {
  const AlarmGuideNotificationsRequested();
}

class AlarmGuideFullScreenIntentRequested extends AlarmGuideEvent {
  const AlarmGuideFullScreenIntentRequested();
}

class AlarmGuideBatterySettingsRequested extends AlarmGuideEvent {
  const AlarmGuideBatterySettingsRequested();
}

class AlarmGuideAutostartConfirmed extends AlarmGuideEvent {
  const AlarmGuideAutostartConfirmed();
}

class AlarmGuideTestAlarmScheduled extends AlarmGuideEvent {
  const AlarmGuideTestAlarmScheduled();
}

class AlarmGuideFeedbackCleared extends AlarmGuideEvent {
  const AlarmGuideFeedbackCleared();
}

class AlarmGuideStarted extends AlarmGuideEvent {
  const AlarmGuideStarted();
}

class AlarmGuideEnabledToggled extends AlarmGuideEvent {
  const AlarmGuideEnabledToggled(this.enabled);
  final bool enabled;
  @override
  List<Object?> get props => [enabled];
}

class AlarmGuideLeadMinutesChanged extends AlarmGuideEvent {
  const AlarmGuideLeadMinutesChanged(this.minutes);
  final int minutes;
  @override
  List<Object?> get props => [minutes];
}

class AlarmGuideSnoozeMinutesChanged extends AlarmGuideEvent {
  const AlarmGuideSnoozeMinutesChanged(this.minutes);
  final int minutes;
  @override
  List<Object?> get props => [minutes];
}

class AlarmGuideRingtoneSelected extends AlarmGuideEvent {
  const AlarmGuideRingtoneSelected({
    required this.key,
    required this.name,
    this.uri,
  });
  final String key;
  final String name;
  final String? uri;
  @override
  List<Object?> get props => [key, name, uri];
}

class AlarmGuidePreviewToggled extends AlarmGuideEvent {
  const AlarmGuidePreviewToggled({required this.key, this.uri});
  final String key;
  final String? uri;
  @override
  List<Object?> get props => [key, uri];
}

class AlarmGuidePreviewStopped extends AlarmGuideEvent {
  const AlarmGuidePreviewStopped();
}

class AlarmGuideCustomRingtonePicked extends AlarmGuideEvent {
  const AlarmGuideCustomRingtonePicked();
}

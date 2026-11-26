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

class AlarmGuideBatterySettingsRequested extends AlarmGuideEvent {
  const AlarmGuideBatterySettingsRequested();
}

class AlarmGuideTestAlarmScheduled extends AlarmGuideEvent {
  const AlarmGuideTestAlarmScheduled();
}

class AlarmGuideFeedbackCleared extends AlarmGuideEvent {
  const AlarmGuideFeedbackCleared();
}

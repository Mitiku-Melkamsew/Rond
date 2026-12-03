import 'package:equatable/equatable.dart';

import '../../../../core/theme/app_theme_preference.dart';

sealed class AccountEvent extends Equatable {
  const AccountEvent();
  @override
  List<Object?> get props => [];
}

class AccountStarted extends AccountEvent {
  const AccountStarted();
}

class AccountAlarmsToggled extends AccountEvent {
  const AccountAlarmsToggled(this.enabled);
  final bool enabled;
  @override
  List<Object?> get props => [enabled];
}

class AccountLeadMinutesChanged extends AccountEvent {
  const AccountLeadMinutesChanged(this.minutes);
  final int minutes;
  @override
  List<Object?> get props => [minutes];
}

class AccountPasswordSubmitted extends AccountEvent {
  const AccountPasswordSubmitted(this.newPassword);
  final String newPassword;
  @override
  List<Object?> get props => [newPassword];
}

class AccountFeedbackCleared extends AccountEvent {
  const AccountFeedbackCleared();
}

class AccountEthiopianClockToggled extends AccountEvent {
  const AccountEthiopianClockToggled(this.enabled);
  final bool enabled;
  @override
  List<Object?> get props => [enabled];
}

class AccountEthiopianCalendarToggled extends AccountEvent {
  const AccountEthiopianCalendarToggled(this.enabled);
  final bool enabled;
  @override
  List<Object?> get props => [enabled];
}

class AccountThemeModeChanged extends AccountEvent {
  const AccountThemeModeChanged(this.mode);
  final AppThemePreference mode;
  @override
  List<Object?> get props => [mode];
}

class AccountAlarmReadinessChecked extends AccountEvent {
  const AccountAlarmReadinessChecked();
}

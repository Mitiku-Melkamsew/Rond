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
  const AccountPasswordSubmitted(this.newPassword, {this.currentPassword});
  final String newPassword;
  final String? currentPassword;
  @override
  List<Object?> get props => [newPassword, currentPassword];
}

class AccountProfileSubmitted extends AccountEvent {
  const AccountProfileSubmitted({
    required this.firstName,
    required this.lastName,
    required this.phone,
  });
  final String firstName;
  final String lastName;
  final String phone;
  @override
  List<Object?> get props => [firstName, lastName, phone];
}

class AccountSnoozeMinutesChanged extends AccountEvent {
  const AccountSnoozeMinutesChanged(this.minutes);
  final int minutes;
  @override
  List<Object?> get props => [minutes];
}

class AccountRingtoneChanged extends AccountEvent {
  const AccountRingtoneChanged({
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

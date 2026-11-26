import 'package:equatable/equatable.dart';

import '../../../auth/domain/entities/current_user.dart';
import 'alarm_settings_data.dart';

class AccountData extends Equatable {
  const AccountData(this.user, this.alarm);

  final CurrentUser user;
  final AlarmSettingsData alarm;

  @override
  List<Object?> get props => [user, alarm];
}

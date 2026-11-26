import 'package:equatable/equatable.dart';

import 'app_user.dart';

class UserAdminItem extends Equatable {
  const UserAdminItem(this.user, this.upcomingShifts);

  final AppUser user;
  final int upcomingShifts;

  @override
  List<Object?> get props => [user, upcomingShifts];
}

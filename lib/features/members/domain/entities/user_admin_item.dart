import 'package:equatable/equatable.dart';

import 'app_user.dart';

class UserAdminItem extends Equatable {
  const UserAdminItem(
    this.user,
    this.upcomingShifts, {
    this.placeNames = const [],
  });

  final AppUser user;
  final int upcomingShifts;

  /// Names of the places this user belongs to (empty = no place), sorted.
  final List<String> placeNames;

  @override
  List<Object?> get props => [user, upcomingShifts, placeNames];
}

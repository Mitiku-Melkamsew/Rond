import 'package:equatable/equatable.dart';

import '../../../alarms/domain/entities/my_shift.dart';
import '../../../members/domain/entities/app_user.dart';
import '../../../schedule/domain/entities/shift.dart';

class OtherPlaceShiftGroup extends Equatable {
  const OtherPlaceShiftGroup({
    required this.placeId,
    required this.placeName,
    required this.shift,
    required this.guards,
  });

  final String placeId;
  final String placeName;
  final Shift shift;
  final List<AppUser> guards;

  @override
  List<Object?> get props => [placeId, placeName, shift, guards];
}

class GuardHomeData extends Equatable {
  const GuardHomeData({
    required this.todayShift,
    required this.todayCompanions,
    required this.otherPlacesSameShiftToday,
    required this.upcomingShifts,
  });

  final MyShift? todayShift;
  final List<AppUser> todayCompanions;
  final List<OtherPlaceShiftGroup> otherPlacesSameShiftToday;
  final List<MyShift> upcomingShifts;

  @override
  List<Object?> get props => [
    todayShift,
    todayCompanions,
    otherPlacesSameShiftToday,
    upcomingShifts,
  ];
}

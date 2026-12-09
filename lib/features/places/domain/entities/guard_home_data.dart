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
    this.alarmsEnabled = true,
    this.coordinator,
    this.nextShift,
    this.nextGuards = const [],
    this.hasWatchTonight = true,
    this.isLastShiftTonight = false,
  });

  /// The next watch to show in the hero: on duty now, otherwise tonight,
  /// otherwise the next upcoming shift (DUT-1).
  final MyShift? todayShift;
  final List<AppUser> todayCompanions;
  final List<OtherPlaceShiftGroup> otherPlacesSameShiftToday;
  final List<MyShift> upcomingShifts;

  /// Global alarm switch from this phone's settings (ALM-4).
  final bool alarmsEnabled;
  final AppUser? coordinator;

  /// The shift immediately following [todayShift] at the same place on the same night
  /// (the guard to call for handover), when one exists.
  final Shift? nextShift;
  final List<AppUser> nextGuards;
  final bool hasWatchTonight;
  final bool isLastShiftTonight;

  @override
  List<Object?> get props => [
    todayShift,
    todayCompanions,
    otherPlacesSameShiftToday,
    upcomingShifts,
    alarmsEnabled,
    coordinator,
    nextShift,
    nextGuards,
    hasWatchTonight,
    isLastShiftTonight,
  ];
}

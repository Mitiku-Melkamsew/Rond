import 'package:equatable/equatable.dart';

import '../../../members/domain/entities/app_user.dart';
import '../../../schedule/domain/entities/shift.dart';

class MyShift extends Equatable {
  const MyShift(
    this.shift,
    this.placeName,
    this.alarmOn, {
    this.companions = const [],
  });

  final Shift shift;
  final String placeName;
  final bool alarmOn;
  final List<AppUser> companions;

  @override
  List<Object?> get props => [shift, placeName, alarmOn, companions];
}

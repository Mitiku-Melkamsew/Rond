import 'package:equatable/equatable.dart';

import '../../../members/domain/entities/app_user.dart';
import '../../../places/domain/entities/place.dart';

/// One chronological entry (shift or gap) on tonight's cross-place timeline.
class TonightTimelineEntry extends Equatable {
  const TonightTimelineEntry({
    required this.place,
    required this.night,
    required this.start,
    required this.end,
    required this.guards,
    this.shiftId,
    this.isManual = false,
    this.isGap = false,
    this.isCurrent = false,
  });

  final Place place;
  final DateTime night;
  final DateTime start;
  final DateTime end;
  final List<AppUser> guards;
  final String? shiftId;
  final bool isManual;
  final bool isGap;
  final bool isCurrent;

  @override
  List<Object?> get props => [
    place,
    night,
    start,
    end,
    guards,
    shiftId,
    isManual,
    isGap,
    isCurrent,
  ];
}

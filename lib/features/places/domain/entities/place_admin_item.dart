import 'package:equatable/equatable.dart';

import '../../../members/domain/entities/app_user.dart';
import 'place.dart';

class PlaceAdminItem extends Equatable {
  const PlaceAdminItem(
    this.place,
    this.slotCount,
    this.coordinators, {
    this.guardCount = 0,
    this.uncoveredCount = 0,
    this.generatedAny = true,
    this.firstGapNight,
  });

  final Place place;
  final int slotCount;
  final List<AppUser> coordinators;
  final int guardCount;

  /// Future uncovered windows in the next 30 nights (SHF-7).
  final int uncoveredCount;

  /// True when at least one upcoming night already has shifts (ROT-1).
  final bool generatedAny;

  /// Earliest night with an uncovered window, if any.
  final DateTime? firstGapNight;

  @override
  List<Object?> get props => [
    place,
    slotCount,
    coordinators,
    guardCount,
    uncoveredCount,
    generatedAny,
    firstGapNight,
  ];
}

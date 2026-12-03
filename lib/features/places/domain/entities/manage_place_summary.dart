import 'package:equatable/equatable.dart';

import '../../../schedule/domain/entities/time_range.dart';
import 'place.dart';
import 'slot.dart';

class ManagePlaceSummary extends Equatable {
  const ManagePlaceSummary({
    required this.place,
    required this.slots,
    required this.guardCount,
    required this.coordinators,
    required this.generatedAny,
    required this.uncoveredCount,
    this.firstGapNight,
    this.firstGapRange,
  });

  final Place place;
  final List<Slot> slots;
  final int guardCount;
  final List<String> coordinators;
  final bool generatedAny;
  final int uncoveredCount;
  final DateTime? firstGapNight;
  final TimeRange? firstGapRange;

  @override
  List<Object?> get props => [
    place,
    slots,
    guardCount,
    coordinators,
    generatedAny,
    uncoveredCount,
    firstGapNight,
    firstGapRange,
  ];
}

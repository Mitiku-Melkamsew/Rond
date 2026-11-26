import 'package:equatable/equatable.dart';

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
  });

  final Place place;
  final List<Slot> slots;
  final int guardCount;
  final List<String> coordinators;
  final bool generatedAny;
  final int uncoveredCount;

  @override
  List<Object?> get props => [
    place,
    slots,
    guardCount,
    coordinators,
    generatedAny,
    uncoveredCount,
  ];
}

import 'package:equatable/equatable.dart';

import 'time_range.dart';

/// 30-day schedule health summary for a place (ROT-1, SHF-7).
class HorizonSummary extends Equatable {
  const HorizonSummary({
    required this.generatedAny,
    required this.uncoveredCount,
    this.firstGapNight,
    this.firstGapRange,
  });

  final bool generatedAny;
  final int uncoveredCount;
  final DateTime? firstGapNight;
  final TimeRange? firstGapRange;

  @override
  List<Object?> get props => [
    generatedAny,
    uncoveredCount,
    firstGapNight,
    firstGapRange,
  ];
}

import 'package:equatable/equatable.dart';

enum ShiftSource { generated, manual }

/// One watch period on one night with its guards. start/end are UTC instants.
class Shift extends Equatable {
  const Shift({
    required this.id,
    required this.placeId,
    required this.start,
    required this.end,
    required this.source,
    required this.guardIds,
    this.slotId,
  });

  final String id;
  final String placeId;
  final String? slotId;
  final DateTime start;
  final DateTime end;
  final ShiftSource source;
  final List<String> guardIds;

  @override
  List<Object?> get props => [
    id,
    placeId,
    slotId,
    start,
    end,
    source,
    guardIds,
  ];
}

/// Output of RotationGenerator / NightRotationPlanner, sent to backend by ScheduleRepository.replaceGeneratedShifts.
class GeneratedShift extends Equatable {
  const GeneratedShift({
    this.slotId,
    required this.start,
    required this.end,
    required this.guardIds,
    this.source = ShiftSource.generated,
  });

  final String? slotId;
  final DateTime start;
  final DateTime end;
  final List<String> guardIds;
  final ShiftSource source;

  Map<String, dynamic> toJson() => {
    'slot_id': slotId,
    'start_at': start.toUtc().toIso8601String(),
    'end_at': end.toUtc().toIso8601String(),
    'guard_ids': guardIds,
    'source': source == ShiftSource.manual ? 'manual' : 'generated',
  };

  @override
  List<Object?> get props => [slotId, start, end, guardIds, source];
}

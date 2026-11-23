import 'package:equatable/equatable.dart';

enum ShiftSource { generated, manual }

/// One slot on one night with its guards. start/end are UTC instants.
class Shift extends Equatable {
  const Shift({
    required this.id,
    required this.placeId,
    required this.start,
    required this.end,
    required this.source,
    required this.guardIds,
    this.slotId,
    this.nightDate,
  });
  final String id;
  final String placeId;
  final String? slotId;
  final DateTime? nightDate;
  final DateTime start;
  final DateTime end;
  final ShiftSource source;
  final List<String> guardIds;

  @override
  List<Object?> get props => [
    id,
    placeId,
    slotId,
    nightDate,
    start,
    end,
    source,
    guardIds,
  ];
}

/// Output of RotationGenerator, sent to the backend by ScheduleRepository.replaceGeneratedShifts.
class GeneratedShift extends Equatable {
  const GeneratedShift({
    required this.slotId,
    required this.nightDate,
    required this.start,
    required this.end,
    required this.guardIds,
  });
  final String slotId;
  final DateTime nightDate;
  final DateTime start;
  final DateTime end;
  final List<String> guardIds;

  Map<String, dynamic> toJson() => {
    'slot_id': slotId,
    'night_date':
        '${nightDate.year.toString().padLeft(4, '0')}-'
        '${nightDate.month.toString().padLeft(2, '0')}-${nightDate.day.toString().padLeft(2, '0')}',
    'start_at': start.toUtc().toIso8601String(),
    'end_at': end.toUtc().toIso8601String(),
    'guard_ids': guardIds,
  };

  @override
  List<Object?> get props => [slotId, nightDate, start, end, guardIds];
}

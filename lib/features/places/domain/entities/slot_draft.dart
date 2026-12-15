import 'package:equatable/equatable.dart';

class SlotDraft extends Equatable {
  const SlotDraft({
    this.id,
    required this.startTime,
    required this.startDayOffset,
    required this.durationMinutes,
  });

  final String? id;
  final Duration startTime;
  final int startDayOffset;
  final int durationMinutes;

  @override
  List<Object?> get props => [
    id,
    startTime,
    startDayOffset,
    durationMinutes,
  ];
}

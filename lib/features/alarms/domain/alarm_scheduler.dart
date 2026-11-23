import 'package:equatable/equatable.dart';

class PlannedAlarm extends Equatable {
  const PlannedAlarm({
    required this.shiftId,
    required this.at,
    required this.title,
    required this.body,
  });
  final String shiftId;
  final DateTime at; // UTC
  final String title;
  final String body;

  @override
  List<Object?> get props => [shiftId, at, title, body];
}

/// Platform alarm scheduling, behind an interface until the alarm spike picks an implementation.
abstract interface class AlarmScheduler {
  Future<void> scheduleAll(List<PlannedAlarm> alarms);
  Future<void> cancelAll();
}

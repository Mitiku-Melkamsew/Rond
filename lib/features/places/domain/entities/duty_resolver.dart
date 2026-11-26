import '../../../schedule/domain/entities/shift.dart';

/// BR-4 / DUT-1..3. A guard is on duty when start <= now < end. Overlapping shifts all count.
class DutyResolver {
  const DutyResolver();

  List<Shift> onDuty(List<Shift> shifts, DateTime now) => shifts
      .where((s) => !now.isBefore(s.start) && now.isBefore(s.end))
      .toList();

  /// Earliest shift that starts after [now], or null.
  Shift? nextShift(List<Shift> shifts, DateTime now) {
    final upcoming = shifts.where((s) => s.start.isAfter(now)).toList()
      ..sort((a, b) => a.start.compareTo(b.start));
    return upcoming.isEmpty ? null : upcoming.first;
  }
}

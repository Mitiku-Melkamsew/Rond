import 'package:equatable/equatable.dart';

import 'shift.dart';

class Overlap extends Equatable {
  const Overlap(this.a, this.b);
  final Shift a;
  final Shift b;

  @override
  List<Object?> get props => [a, b];
}

/// SHF-9. Finds shifts (across ALL places) where [guardId] would be on duty twice at the same time.
class OverlapChecker {
  const OverlapChecker();

  List<Overlap> doubleBookings(List<Shift> allShifts, String guardId) =>
      throw UnimplementedError('OverlapChecker.doubleBookings: see SRS SHF-9');
}

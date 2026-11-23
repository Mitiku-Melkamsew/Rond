import 'package:equatable/equatable.dart';

import 'shift.dart';

enum AffectedChange { added, removed }

class AffectedGuard extends Equatable {
  const AffectedGuard({
    required this.userId,
    required this.shiftId,
    required this.change,
  });
  final String userId;
  final String shiftId;
  final AffectedChange change;

  @override
  List<Object?> get props => [userId, shiftId, change];
}

/// AFF-1..3. Compares assignments before and after a change; only upcoming shifts count.
/// The result is a reminder for the coordinator and is never stored.
class AffectedGuardsCalculator {
  const AffectedGuardsCalculator();

  List<AffectedGuard> compute(
    List<Shift> before,
    List<Shift> after,
    DateTime now,
  ) => throw UnimplementedError(
    'AffectedGuardsCalculator.compute: see SRS AFF-1..3',
  );
}

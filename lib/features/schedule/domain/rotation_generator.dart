import 'package:equatable/equatable.dart';

import '../../../core/time/community_time.dart';
import '../../places/domain/place.dart';
import 'shift.dart';

class RotationGuard extends Equatable {
  const RotationGuard({
    required this.userId,
    this.rotationOrder,
    this.fixedSlotId,
  });
  final String userId;
  final int? rotationOrder; // rotating guards only
  final String? fixedSlotId; // fixed guards only

  @override
  List<Object?> get props => [userId, rotationOrder, fixedSlotId];
}

class SlotNight extends Equatable {
  const SlotNight(this.slotId, this.nightDate);
  final String slotId;
  final DateTime nightDate;

  @override
  List<Object?> get props => [slotId, nightDate];
}

/// BR-1, BR-1b, BR-2, BR-3 (SRS 3.2 to 3.4), ROT-1..3. Pure, no I/O.
/// TODO(TDD): write tests first. Required behavior:
///  - one shift per slot per night, even with no guard assigned;
///  - first run uses slot = (floor(i / guardsPerSlot) + d) mod slotCount;
///  - later runs CONTINUE: each rotating guard moves one slot later than on the latest night
///    in [lastSlotIndexByGuard]; new guards take the free slot with the fewest guards;
///  - fixed guards are added to their slot every night and take no rotation position;
///  - skip any (slot, night) in [existing] (manual shifts included).
class RotationGenerator {
  const RotationGenerator(this._time);
  // ignore: unused_field
  final CommunityTime _time;

  List<GeneratedShift> generate({
    required Place place,
    required List<Slot> slots,
    required List<RotationGuard> guards,
    required DateTime fromNight,
    required int nights,
    required Set<SlotNight> existing,
    required Map<String, int> lastSlotIndexByGuard,
  }) => throw UnimplementedError(
    'RotationGenerator.generate: see SRS BR-1, BR-1b, BR-2, BR-3',
  );
}

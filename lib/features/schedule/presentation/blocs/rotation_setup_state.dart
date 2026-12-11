import 'package:equatable/equatable.dart';

import '../../../members/domain/entities/member_item.dart';
import '../../../places/domain/entities/place.dart';
import '../../../places/domain/entities/slot.dart';
import '../../domain/entities/rotation_lineup_planner.dart';

class RotationSetupState extends Equatable {
  const RotationSetupState({
    this.loading = true,
    this.placeId = '',
    this.place,
    this.slots = const [],
    this.activeGuards = const [],
    this.slotByUser = const {},
    this.fixedUsers = const {},
    this.lineupSeeded = false,
    this.saving = false,
    this.error,
    this.previewLineup,
    this.slotsApplied = false,
  });

  final bool loading;
  final String placeId;
  final Place? place;
  final List<Slot> slots;
  final List<MemberItem> activeGuards;
  final Map<String, String> slotByUser;
  final Set<String> fixedUsers;
  final bool lineupSeeded;
  final bool saving;
  final String? error;
  final Map<String, int>? previewLineup;
  final bool slotsApplied;

  bool get isChronological => RotationLineupPlanner.isChronological(slots);

  List<Slot> get chronologicalSlots =>
      RotationLineupPlanner.chronologicalOrder(slots);

  bool get lineupComplete => RotationLineupPlanner.isLineupComplete(
    slots: slots,
    activeGuards: activeGuards,
    slotByUser: slotByUser,
  );

  List<MemberItem> get unassignedGuards => [
    for (final g in activeGuards)
      if (!slotByUser.containsKey(g.user.id)) g,
  ];

  RotationSetupState copyWith({
    bool? loading,
    String? placeId,
    Place? place,
    bool clearPlace = false,
    List<Slot>? slots,
    List<MemberItem>? activeGuards,
    Map<String, String>? slotByUser,
    Set<String>? fixedUsers,
    bool? lineupSeeded,
    bool? saving,
    String? error,
    bool clearError = false,
    Map<String, int>? previewLineup,
    bool clearPreviewLineup = false,
    bool? slotsApplied,
  }) => RotationSetupState(
    loading: loading ?? this.loading,
    placeId: placeId ?? this.placeId,
    place: clearPlace ? null : (place ?? this.place),
    slots: slots ?? this.slots,
    activeGuards: activeGuards ?? this.activeGuards,
    slotByUser: slotByUser ?? this.slotByUser,
    fixedUsers: fixedUsers ?? this.fixedUsers,
    lineupSeeded: lineupSeeded ?? this.lineupSeeded,
    saving: saving ?? this.saving,
    error: clearError ? null : (error ?? this.error),
    previewLineup: clearPreviewLineup
        ? null
        : (previewLineup ?? this.previewLineup),
    slotsApplied: slotsApplied ?? this.slotsApplied,
  );

  @override
  List<Object?> get props => [
    loading,
    placeId,
    place,
    slots,
    activeGuards,
    slotByUser,
    fixedUsers,
    lineupSeeded,
    saving,
    error,
    previewLineup,
  ];
}

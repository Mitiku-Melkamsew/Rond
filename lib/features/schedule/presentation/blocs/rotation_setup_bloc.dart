import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/clock/clock.dart';
import '../../../../core/result/result.dart';
import '../../../../core/util/combine_latest.dart';
import '../../../../core/util/run_action.dart';
import '../../../members/domain/entities/member_item.dart';
import '../../../members/domain/usecases/watch_members.dart';
import '../../../places/domain/entities/place.dart';
import '../../../places/domain/entities/slot.dart';
import '../../../places/domain/entities/slot_draft.dart';
import '../../../places/domain/usecases/delete_slot.dart';
import '../../../places/domain/usecases/reorder_slots.dart';
import '../../../places/domain/usecases/replace_slots.dart';
import '../../../places/domain/usecases/save_slot.dart';
import '../../../places/domain/usecases/watch_place.dart';
import '../../../places/domain/usecases/watch_place_slots.dart';
import '../../domain/entities/night_rotation_planner.dart';
import '../../domain/entities/night_view.dart';
import '../../domain/entities/rotation_lineup_planner.dart';
import '../../domain/entities/schedule_data.dart';
import '../../domain/usecases/save_rotation_lineup.dart';
import '../../domain/usecases/watch_schedule_data.dart';
import 'rotation_setup_event.dart';
import 'rotation_setup_state.dart';

class RotationSetupBloc extends Bloc<RotationSetupEvent, RotationSetupState> {
  RotationSetupBloc(
    this._watchPlace,
    this._watchSlots,
    this._watchMembers,
    this._watchScheduleData,
    this._saveSlot,
    this._deleteSlot,
    this._replaceSlots,
    this._reorderSlots,
    this._saveLineup,
    this._nights,
    this._clock,
  ) : super(const RotationSetupState()) {
    on<RotationSetupStarted>(_onStarted);
    on<RotationSetupSlotSaved>(_onSlotSaved);
    on<RotationSetupSlotDeleted>(_onSlotDeleted);
    on<RotationSetupSlotsReordered>(_onSlotsReordered);
    on<RotationSetupGuardAssigned>(_onGuardAssigned);
    on<RotationSetupGuardFixedToggled>(_onGuardFixedToggled);
    on<RotationSetupGuardUnassigned>(_onGuardUnassigned);
    on<RotationSetupGenerateRequested>(_onGenerateRequested);
    on<RotationSetupNavigationCleared>(_onNavigationCleared);
    on<RotationSetupSlotsApplied>(_onSlotsApplied);
  }

  final WatchPlace _watchPlace;
  final WatchPlaceSlots _watchSlots;
  final WatchMembers _watchMembers;
  final WatchScheduleData _watchScheduleData;
  final SaveSlot _saveSlot;
  final DeleteSlot _deleteSlot;
  final ReplaceSlots _replaceSlots;
  final ReorderSlots _reorderSlots;
  final SaveRotationLineup _saveLineup;
  final NightViewBuilder _nights;
  final Clock _clock;

  Future<void> _onStarted(
    RotationSetupStarted event,
    Emitter<RotationSetupState> emit,
  ) {
    emit(state.copyWith(placeId: event.placeId));
    final stream = combineLatest<List<dynamic>>([
      _watchPlace(event.placeId),
      _watchSlots(event.placeId),
      _watchMembers(event.placeId),
      _watchScheduleData(event.placeId),
    ], (v) => v);

    return emit.forEach<List<dynamic>>(
      stream,
      onData: (v) {
        final place = v[0] as Place?;
        final slots = [...(v[1] as List<Slot>)]
          ..sort((a, b) => a.position.compareTo(b.position));
        final members = v[2] as MembersData;
        final sched = v[3] as ScheduleData?;
        final activeGuards = [
          for (final m in members.items)
            if (m.membership.isGuard && m.user.isActive) m,
        ];
        final activeIds = {for (final g in activeGuards) g.user.id};
        final validSlotIds = {for (final s in slots) s.id};

        var slotByUser = <String, String>{...state.slotByUser}
          ..removeWhere(
            (uid, sid) =>
                !activeIds.contains(uid) || !validSlotIds.contains(sid),
          );
        var fixedUsers = <String>{...state.fixedUsers}
          ..removeWhere(
            (uid) => !activeIds.contains(uid) || !slotByUser.containsKey(uid),
          );
        var seeded = state.lineupSeeded;

        if (!seeded && slots.isNotEmpty && activeGuards.isNotEmpty) {
          seeded = true;
          final initial = RotationLineupPlanner.seedInitialLineup(
            sortedSlots: slots,
            activeGuards: activeGuards,
            shifts: sched?.shifts ?? const [],
            nights: _nights,
            now: _clock.now(),
          );
          slotByUser = initial.slotByUser;
          fixedUsers = initial.fixedUsers;
        }

        return state.copyWith(
          loading: false,
          place: place,
          clearPlace: place == null,
          slots: slots,
          activeGuards: activeGuards,
          slotByUser: slotByUser,
          fixedUsers: fixedUsers,
          lineupSeeded: seeded,
        );
      },
    );
  }

  Future<void> _runWrite(
    Future<Result<void>> op,
    Emitter<RotationSetupState> emit,
  ) async {
    final res = await op;
    if (res is Err<void>) {
      emit(state.copyWith(error: failureText(res.failure)));
    }
  }

  Future<void> _onSlotSaved(
    RotationSetupSlotSaved event,
    Emitter<RotationSetupState> emit,
  ) => _runWrite(
    _saveSlot(
      placeId: state.placeId,
      existing: event.existing,
      startTime: event.startTime,
      startDayOffset: event.startDayOffset,
      durationMinutes: event.durationMinutes,
    ),
    emit,
  );

  Future<void> _onSlotDeleted(
    RotationSetupSlotDeleted event,
    Emitter<RotationSetupState> emit,
  ) => _runWrite(_deleteSlot(event.slotId), emit);

  Future<void> _onSlotsReordered(
    RotationSetupSlotsReordered event,
    Emitter<RotationSetupState> emit,
  ) => _runWrite(_reorderSlots(state.placeId, event.slotIds), emit);

  void _onGuardAssigned(
    RotationSetupGuardAssigned event,
    Emitter<RotationSetupState> emit,
  ) {
    final slotByUser = {...state.slotByUser}..[event.userId] = event.slotId;
    final fixedUsers = {...state.fixedUsers};
    if (event.isFixed) {
      fixedUsers.add(event.userId);
    } else {
      fixedUsers.remove(event.userId);
    }
    emit(state.copyWith(slotByUser: slotByUser, fixedUsers: fixedUsers));
  }

  void _onGuardFixedToggled(
    RotationSetupGuardFixedToggled event,
    Emitter<RotationSetupState> emit,
  ) {
    final fixedUsers = {...state.fixedUsers};
    if (!fixedUsers.remove(event.userId)) {
      fixedUsers.add(event.userId);
    }
    emit(state.copyWith(fixedUsers: fixedUsers));
  }

  void _onGuardUnassigned(
    RotationSetupGuardUnassigned event,
    Emitter<RotationSetupState> emit,
  ) {
    final slotByUser = {...state.slotByUser}..remove(event.userId);
    final fixedUsers = {...state.fixedUsers}..remove(event.userId);
    emit(state.copyWith(slotByUser: slotByUser, fixedUsers: fixedUsers));
  }

  Future<void> _onGenerateRequested(
    RotationSetupGenerateRequested event,
    Emitter<RotationSetupState> emit,
  ) async {
    if (state.saving) return;
    emit(state.copyWith(saving: true, clearError: true));
    final res = await _saveLineup(
      slots: state.slots,
      activeGuards: state.activeGuards,
      slotByUser: state.slotByUser,
      fixedUsers: state.fixedUsers,
    );
    switch (res) {
      case Ok<Map<String, int>>(:final value):
        emit(state.copyWith(saving: false, previewLineup: value));
      case Err<Map<String, int>>(:final failure):
        emit(state.copyWith(saving: false, error: failureText(failure)));
    }
  }

  void _onNavigationCleared(
    RotationSetupNavigationCleared event,
    Emitter<RotationSetupState> emit,
  ) => emit(
    state.copyWith(
      clearError: true,
      clearPreviewLineup: true,
      slotsApplied: false,
    ),
  );

  Future<void> _onSlotsApplied(
    RotationSetupSlotsApplied event,
    Emitter<RotationSetupState> emit,
  ) async {
    if (state.saving) return;
    final drafts = event.drafts;
    final existing = state.slots;
    if (_matchesExisting(existing, drafts)) {
      emit(state.copyWith(slotsApplied: true));
      return;
    }
    final replacement = [
      for (var i = 0; i < drafts.length; i++)
        SlotDraft(
          id: i < existing.length ? existing[i].id : null,
          startTime: drafts[i].startTime,
          startDayOffset: drafts[i].startDayOffset,
          durationMinutes: drafts[i].durationMinutes,
        ),
    ];
    emit(state.copyWith(saving: true, clearError: true));
    final res = await _replaceSlots(placeId: state.placeId, slots: replacement);
    switch (res) {
      case Ok<void>():
        emit(state.copyWith(saving: false, slotsApplied: true));
      case Err<void>(:final failure):
        emit(state.copyWith(saving: false, error: failureText(failure)));
    }
  }

  bool _matchesExisting(List<Slot> slots, List<NightShiftDraft> drafts) {
    if (slots.length != drafts.length) return false;
    for (var i = 0; i < slots.length; i++) {
      final s = slots[i];
      final d = drafts[i];
      if (s.startTime != d.startTime ||
          s.startDayOffset != d.startDayOffset ||
          s.durationMinutes != d.durationMinutes) {
        return false;
      }
    }
    return true;
  }
}

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/result/result.dart';
import '../../../../core/util/run_action.dart';
import '../../../schedule/domain/entities/affected_guard.dart';
import '../../domain/entities/member_item.dart';
import '../../domain/usecases/count_upcoming_shifts.dart';
import '../../domain/usecases/move_member.dart';
import '../../domain/usecases/remove_member.dart';
import '../../domain/usecases/set_user_availability.dart';
import '../../domain/usecases/update_membership.dart';
import '../../domain/usecases/watch_members.dart';
import 'members_event.dart';
import 'members_state.dart';

class MembersBloc extends Bloc<MembersEvent, MembersState> {
  MembersBloc(
    this._watchMembers,
    this._moveMember,
    this._updateMembership,
    this._removeMember,
    this._countUpcomingShifts, {
    SetUserAvailability? setUserAvailability,
  }) : _setUserAvailability = setUserAvailability,
       super(const MembersState()) {
    on<MembersStarted>(_onStarted);
    on<MemberMoved>(_onMoved);
    on<MemberFixedSlotChanged>(_onFixedSlotChanged);
    on<MemberGuardToggled>(_onGuardToggled);
    on<MemberCoordinatorToggled>(_onCoordinatorToggled);
    on<MemberAvailabilityChanged>(_onAvailabilityChanged);
    on<MemberRemovalRequested>(_onRemovalRequested);
    on<MemberRemovalConfirmed>(_onRemovalConfirmed);
    on<MembersFeedbackCleared>(_onFeedbackCleared);
  }

  final WatchMembers _watchMembers;
  final MoveMember _moveMember;
  final UpdateMembership _updateMembership;
  final RemoveMember _removeMember;
  final CountUpcomingShifts _countUpcomingShifts;
  final SetUserAvailability? _setUserAvailability;

  Future<void> _onStarted(MembersStarted event, Emitter<MembersState> emit) {
    emit(state.copyWith(placeId: event.placeId));
    return emit.forEach<MembersData>(
      _watchMembers(event.placeId),
      onData: (data) => state.copyWith(loading: false, data: data),
    );
  }

  int get _nextOrder =>
      state.data.items
          .map((i) => i.membership.rotationOrder ?? -1)
          .fold<int>(-1, (a, b) => a > b ? a : b) +
      1;

  Future<void> _runWrite(
    Future<Result<void>> op,
    Emitter<MembersState> emit,
  ) async {
    final res = await op;
    if (res is Err<void>) {
      emit(state.copyWith(error: failureText(res.failure)));
    }
  }

  Future<void> _onMoved(MemberMoved event, Emitter<MembersState> emit) =>
      _runWrite(
        _moveMember(
          placeId: state.placeId,
          membershipId: event.membershipId,
          delta: event.delta,
        ),
        emit,
      );

  Future<void> _onFixedSlotChanged(
    MemberFixedSlotChanged event,
    Emitter<MembersState> emit,
  ) {
    final slotId = event.slotId;
    final updated = (slotId == null || slotId.isEmpty)
        ? event.membership.copyWithValues(
            rotationOrder: _nextOrder,
            clearFixedSlotId: true,
          )
        : event.membership.copyWithValues(
            clearRotationOrder: true,
            fixedSlotId: slotId,
          );
    return _runWrite(_updateMembership(updated), emit);
  }

  Future<void> _onGuardToggled(
    MemberGuardToggled event,
    Emitter<MembersState> emit,
  ) {
    final m = event.membership;
    final updated = m.isGuard
        ? m.copyWithValues(
            isGuard: false,
            clearRotationOrder: true,
            clearFixedSlotId: true,
          )
        : m.copyWithValues(isGuard: true, rotationOrder: _nextOrder);
    return _runWrite(_updateMembership(updated), emit);
  }

  Future<void> _onCoordinatorToggled(
    MemberCoordinatorToggled event,
    Emitter<MembersState> emit,
  ) => _runWrite(
    _updateMembership(
      event.membership.copyWithValues(
        isCoordinator: !event.membership.isCoordinator,
      ),
    ),
    emit,
  );

  Future<void> _onRemovalRequested(
    MemberRemovalRequested event,
    Emitter<MembersState> emit,
  ) async {
    final upcoming = await _countUpcomingShifts(
      event.item.membership.userId,
      placeId: state.placeId,
    );
    emit(
      state.copyWith(
        removePrompt: MemberRemovePrompt(
          item: event.item,
          upcomingShifts: upcoming,
        ),
      ),
    );
  }

  Future<void> _onRemovalConfirmed(
    MemberRemovalConfirmed event,
    Emitter<MembersState> emit,
  ) async {
    emit(state.copyWith(clearRemovePrompt: true));
    final res = await _removeMember(event.item.membership.id);
    if (res is Err<void>) {
      emit(state.copyWith(error: failureText(res.failure)));
      return;
    }
    if (event.upcomingShifts > 0) {
      emit(
        state.copyWith(
          affectedRows: [
            AffectedRow(
              name: event.item.user.displayName,
              phone: event.item.user.phone,
              description:
                  'Removed from this place, ${event.upcomingShifts} upcoming shifts still assigned',
            ),
          ],
        ),
      );
    }
  }

  Future<void> _onAvailabilityChanged(
    MemberAvailabilityChanged event,
    Emitter<MembersState> emit,
  ) async {
    final op = _setUserAvailability;
    if (op == null) return;
    final upcomingShifts = event.until == null
        ? 0
        : await _countUpcomingShifts(event.userId, placeId: state.placeId);
    final result = await op(
      userId: event.userId,
      until: event.until,
      reason: event.reason,
    );
    if (result case Err<void>(:final failure)) {
      emit(state.copyWith(error: failureText(failure)));
      return;
    }
    final item = state.data.items
        .where((item) => item.user.id == event.userId)
        .firstOrNull;
    if (event.until != null && upcomingShifts > 0 && item != null) {
      emit(
        state.copyWith(
          affectedRows: [
            AffectedRow(
              name: item.user.displayName,
              phone: item.user.phone,
              description:
                  'Marked unavailable, $upcomingShifts upcoming shifts still assigned',
            ),
          ],
        ),
      );
    }
  }

  void _onFeedbackCleared(
    MembersFeedbackCleared event,
    Emitter<MembersState> emit,
  ) => emit(
    state.copyWith(
      clearError: true,
      clearRemovePrompt: true,
      clearAffectedRows: true,
    ),
  );
}

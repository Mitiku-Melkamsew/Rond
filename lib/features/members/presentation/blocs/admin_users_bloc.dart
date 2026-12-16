import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/result/result.dart';
import '../../../../core/util/run_action.dart';
import '../../../schedule/domain/entities/affected_guard.dart';
import '../../domain/entities/user_admin_item.dart';
import '../../domain/usecases/reset_password.dart';
import '../../domain/usecases/set_user_active.dart';
import '../../domain/usecases/set_user_availability.dart';
import '../../domain/usecases/watch_user_admin_items.dart';
import 'admin_users_event.dart';
import 'admin_users_state.dart';

class AdminUsersBloc extends Bloc<AdminUsersEvent, AdminUsersState> {
  AdminUsersBloc(
    this._watchUsers,
    this._resetPassword,
    this._setUserActive,
    this._setUserAvailability,
  ) : super(const AdminUsersState()) {
    on<AdminUsersStarted>(_onStarted);
    on<AdminUsersQueryChanged>(_onQueryChanged);
    on<AdminUsersFilterChanged>(_onFilterChanged);
    on<AdminUserPasswordReset>(_onPasswordReset);
    on<AdminUserActiveUpdated>(_onActiveUpdated);
    on<AdminUserAvailabilityUpdated>(_onAvailabilityUpdated);
    on<AdminUsersFeedbackCleared>(_onFeedbackCleared);
  }

  final WatchUserAdminItems _watchUsers;
  final ResetPassword _resetPassword;
  final SetUserActive _setUserActive;
  final SetUserAvailability _setUserAvailability;

  Future<void> _onStarted(
    AdminUsersStarted event,
    Emitter<AdminUsersState> emit,
  ) => emit.forEach<List<UserAdminItem>>(
    _watchUsers(),
    onData: (items) => state.copyWith(loading: false, items: items),
  );

  void _onQueryChanged(
    AdminUsersQueryChanged event,
    Emitter<AdminUsersState> emit,
  ) => emit(state.copyWith(query: event.query));

  void _onFilterChanged(
    AdminUsersFilterChanged event,
    Emitter<AdminUsersState> emit,
  ) => emit(state.copyWith(filter: event.filter));

  Future<void> _onPasswordReset(
    AdminUserPasswordReset event,
    Emitter<AdminUsersState> emit,
  ) async {
    final res = await _resetPassword(
      userId: event.userId,
      password: event.password,
    );
    switch (res) {
      case Ok<void>():
        emit(state.copyWith(feedback: 'Password changed', isError: false));
      case Err<void>(:final failure):
        emit(state.copyWith(feedback: failureText(failure), isError: true));
    }
  }

  Future<void> _onActiveUpdated(
    AdminUserActiveUpdated event,
    Emitter<AdminUsersState> emit,
  ) async {
    final item = event.item;
    final res = await _setUserActive(
      userId: item.user.id,
      active: event.active,
    );
    if (res is Err<void>) {
      emit(state.copyWith(feedback: failureText(res.failure), isError: true));
      return;
    }
    if (event.active) {
      emit(
        state.copyWith(
          feedback: '${item.user.displayName} account reactivated',
          isError: false,
        ),
      );
      return;
    }
    if (item.upcomingShifts > 0) {
      emit(
        state.copyWith(
          affectedRows: [
            AffectedRow(
              name: item.user.displayName,
              phone: item.user.phone,
              description:
                  'Account deactivated, ${item.upcomingShifts} upcoming shifts still assigned',
            ),
          ],
        ),
      );
    }
  }

  Future<void> _onAvailabilityUpdated(
    AdminUserAvailabilityUpdated event,
    Emitter<AdminUsersState> emit,
  ) async {
    final res = await _setUserAvailability(
      userId: event.userId,
      until: event.until,
      reason: event.reason,
    );
    if (res is Err<void>) {
      emit(state.copyWith(feedback: failureText(res.failure), isError: true));
      return;
    }
    final item = state.items
        .where((item) => item.user.id == event.userId)
        .firstOrNull;
    final user = item?.user;
    emit(
      state.copyWith(
        feedback: user == null
            ? 'Availability updated'
            : '${user.displayName} marked ${event.until == null ? 'available' : 'unavailable'}',
        isError: false,
        affectedRows:
            event.until != null && item != null && item.upcomingShifts > 0
            ? [
                AffectedRow(
                  name: item.user.displayName,
                  phone: item.user.phone,
                  description:
                      'Marked unavailable, ${item.upcomingShifts} upcoming shifts still assigned',
                ),
              ]
            : null,
      ),
    );
  }

  void _onFeedbackCleared(
    AdminUsersFeedbackCleared event,
    Emitter<AdminUsersState> emit,
  ) => emit(
    state.copyWith(
      clearFeedback: true,
      isError: false,
      clearAffectedRows: true,
    ),
  );
}

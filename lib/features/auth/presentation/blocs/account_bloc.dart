import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/result/result.dart';
import '../../../../core/util/run_action.dart';
import '../../../alarms/domain/entities/account_data.dart';
import '../../../alarms/domain/usecases/save_alarm_settings.dart';
import '../../../alarms/domain/usecases/watch_account.dart';
import '../../domain/usecases/change_password.dart';
import 'account_event.dart';
import 'account_state.dart';

class AccountBloc extends Bloc<AccountEvent, AccountState> {
  AccountBloc(this._watchAccount, this._saveAlarmSettings, this._changePassword)
    : super(const AccountState()) {
    on<AccountStarted>(_onStarted);
    on<AccountAlarmsToggled>(_onAlarmsToggled);
    on<AccountLeadMinutesChanged>(_onLeadMinutesChanged);
    on<AccountEthiopianClockToggled>(_onEthiopianClockToggled);
    on<AccountEthiopianCalendarToggled>(_onEthiopianCalendarToggled);
    on<AccountPasswordSubmitted>(_onPasswordSubmitted);
    on<AccountFeedbackCleared>(_onFeedbackCleared);
  }

  final WatchAccount _watchAccount;
  final SaveAlarmSettings _saveAlarmSettings;
  final ChangePassword _changePassword;

  Future<void> _onStarted(AccountStarted event, Emitter<AccountState> emit) =>
      emit.forEach<AccountData?>(
        _watchAccount(),
        onData: (data) =>
            state.copyWith(loading: false, data: data, clearData: data == null),
      );

  Future<void> _onAlarmsToggled(
    AccountAlarmsToggled event,
    Emitter<AccountState> emit,
  ) async {
    final alarm = state.data?.alarm;
    if (alarm == null) return;
    await _saveAlarmSettings(alarm.copyWith(enabled: event.enabled));
  }

  Future<void> _onLeadMinutesChanged(
    AccountLeadMinutesChanged event,
    Emitter<AccountState> emit,
  ) async {
    final alarm = state.data?.alarm;
    if (alarm == null) return;
    await _saveAlarmSettings(alarm.copyWith(leadMinutes: event.minutes));
  }

  Future<void> _onEthiopianClockToggled(
    AccountEthiopianClockToggled event,
    Emitter<AccountState> emit,
  ) async {
    final alarm = state.data?.alarm;
    if (alarm == null) return;
    await _saveAlarmSettings(alarm.copyWith(useEthiopianClock: event.enabled));
  }

  Future<void> _onEthiopianCalendarToggled(
    AccountEthiopianCalendarToggled event,
    Emitter<AccountState> emit,
  ) async {
    final alarm = state.data?.alarm;
    if (alarm == null) return;
    await _saveAlarmSettings(
      alarm.copyWith(useEthiopianCalendar: event.enabled),
    );
  }

  Future<void> _onPasswordSubmitted(
    AccountPasswordSubmitted event,
    Emitter<AccountState> emit,
  ) async {
    emit(state.copyWith(busy: true, clearFeedback: true, isError: false));
    final res = await _changePassword(event.newPassword);
    switch (res) {
      case Ok<void>():
        emit(
          state.copyWith(
            busy: false,
            feedback: 'Password changed',
            isError: false,
          ),
        );
      case Err<void>(:final failure):
        emit(
          state.copyWith(
            busy: false,
            feedback: failureText(failure),
            isError: true,
          ),
        );
    }
  }

  void _onFeedbackCleared(
    AccountFeedbackCleared event,
    Emitter<AccountState> emit,
  ) => emit(state.copyWith(clearFeedback: true, isError: false));
}

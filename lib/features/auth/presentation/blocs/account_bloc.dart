import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/result/result.dart';
import '../../../../core/util/run_action.dart';
import '../../../alarms/domain/entities/account_data.dart';
import '../../../alarms/domain/repositories/alarm_permissions.dart';
import '../../../alarms/domain/repositories/alarm_settings_repository.dart';
import '../../../alarms/domain/usecases/save_alarm_settings.dart';
import '../../../alarms/domain/usecases/watch_account.dart';
import '../../domain/usecases/change_password.dart';
import '../../domain/usecases/update_profile.dart';
import 'account_event.dart';
import 'account_state.dart';

class AccountBloc extends Bloc<AccountEvent, AccountState> {
  AccountBloc(
    this._watchAccount,
    this._saveAlarmSettings,
    this._changePassword, [
    this._settingsRepo,
    this._alarmPermissions,
    this._updateProfile,
  ]) : super(const AccountState()) {
    on<AccountStarted>(_onStarted);
    on<AccountAlarmsToggled>(_onAlarmsToggled);
    on<AccountLeadMinutesChanged>(_onLeadMinutesChanged);
    on<AccountSnoozeMinutesChanged>(_onSnoozeMinutesChanged);
    on<AccountRingtoneChanged>(_onRingtoneChanged);
    on<AccountEthiopianClockToggled>(_onEthiopianClockToggled);
    on<AccountEthiopianCalendarToggled>(_onEthiopianCalendarToggled);
    on<AccountThemeModeChanged>(_onThemeModeChanged);
    on<AccountPasswordSubmitted>(_onPasswordSubmitted);
    on<AccountProfileSubmitted>(_onProfileSubmitted);
    on<AccountFeedbackCleared>(_onFeedbackCleared);
    on<AccountAlarmReadinessChecked>(_onAlarmReadinessChecked);
  }

  final WatchAccount _watchAccount;
  final SaveAlarmSettings _saveAlarmSettings;
  final ChangePassword _changePassword;
  final AlarmSettingsRepository? _settingsRepo;
  final AlarmPermissions? _alarmPermissions;
  final UpdateProfile? _updateProfile;

  Future<void> _checkAlarmReadiness(Emitter<AccountState> emit) async {
    final perms = _alarmPermissions;
    if (perms == null) return;
    try {
      final status = await perms.checkStatus();
      if (!isClosed) {
        emit(
          state.copyWith(
            alarmSetupIncomplete: status.hasIncomplete,
            missingChecks: status.missingCount,
          ),
        );
      }
    } catch (_) {}
  }

  Future<void> _onStarted(AccountStarted event, Emitter<AccountState> emit) =>
      Future.wait([
        emit.forEach<AccountData?>(
          _watchAccount(),
          onData: (data) => state.copyWith(
            loading: false,
            data: data,
            clearData: data == null,
          ),
        ),
        _checkAlarmReadiness(emit),
      ]);

  Future<void> _onAlarmReadinessChecked(
    AccountAlarmReadinessChecked event,
    Emitter<AccountState> emit,
  ) => _checkAlarmReadiness(emit);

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

  Future<void> _onSnoozeMinutesChanged(
    AccountSnoozeMinutesChanged event,
    Emitter<AccountState> emit,
  ) async {
    final alarm = state.data?.alarm;
    if (alarm == null) return;
    await _saveAlarmSettings(alarm.copyWith(snoozeMinutes: event.minutes));
  }

  Future<void> _onRingtoneChanged(
    AccountRingtoneChanged event,
    Emitter<AccountState> emit,
  ) async {
    final alarm = state.data?.alarm;
    if (alarm == null) return;
    await _saveAlarmSettings(
      alarm.copyWith(
        ringtoneKey: event.key,
        ringtoneName: event.name,
        ringtoneUri: event.uri,
        clearRingtoneUri: event.uri == null,
      ),
    );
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

  Future<void> _onThemeModeChanged(
    AccountThemeModeChanged event,
    Emitter<AccountState> emit,
  ) async {
    final alarm = state.data?.alarm;
    if (alarm == null) return;
    final updated = alarm.copyWith(themeMode: event.mode);
    // Theme is a display preference: save it without rescheduling alarms.
    final repo = _settingsRepo;
    if (repo != null) {
      await repo.save(updated);
    } else {
      await _saveAlarmSettings(updated);
    }
  }

  Future<void> _onPasswordSubmitted(
    AccountPasswordSubmitted event,
    Emitter<AccountState> emit,
  ) async {
    emit(
      state.copyWith(
        busy: true,
        clearFeedback: true,
        clearFieldError: true,
        isError: false,
        saved: false,
      ),
    );
    final res = await _changePassword(
      event.newPassword,
      currentPassword: event.currentPassword,
    );
    switch (res) {
      case Ok<void>():
        emit(
          state.copyWith(
            busy: false,
            feedback: 'Password changed',
            isError: false,
            saved: true,
          ),
        );
      case Err<void>(:final failure):
        final msg = failureText(failure);
        emit(
          state.copyWith(
            busy: false,
            feedback: msg,
            fieldError: msg,
            isError: true,
            saved: false,
          ),
        );
    }
  }

  Future<void> _onProfileSubmitted(
    AccountProfileSubmitted event,
    Emitter<AccountState> emit,
  ) async {
    final update = _updateProfile;
    if (update == null) return;
    emit(
      state.copyWith(
        busy: true,
        clearFeedback: true,
        clearFieldError: true,
        isError: false,
        saved: false,
      ),
    );
    final res = await update(
      firstName: event.firstName,
      lastName: event.lastName,
      phone: event.phone,
    );
    switch (res) {
      case Ok<void>():
        emit(
          state.copyWith(
            busy: false,
            feedback: 'Profile saved',
            isError: false,
            saved: true,
          ),
        );
      case Err<void>(:final failure):
        final msg = failureText(failure);
        emit(
          state.copyWith(
            busy: false,
            feedback: msg,
            fieldError: msg,
            isError: true,
            saved: false,
          ),
        );
    }
  }

  void _onFeedbackCleared(
    AccountFeedbackCleared event,
    Emitter<AccountState> emit,
  ) => emit(
    state.copyWith(
      clearFeedback: true,
      clearFieldError: true,
      isError: false,
      saved: false,
    ),
  );
}

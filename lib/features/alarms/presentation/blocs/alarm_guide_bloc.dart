import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/repositories/alarm_permissions.dart';
import '../../domain/usecases/schedule_test_alarm.dart';
import 'alarm_guide_event.dart';
import 'alarm_guide_state.dart';

class AlarmGuideBloc extends Bloc<AlarmGuideEvent, AlarmGuideState> {
  AlarmGuideBloc(this._permissions, this._scheduleTestAlarm)
    : super(const AlarmGuideState()) {
    on<AlarmGuideRefreshed>(_onRefreshed);
    on<AlarmGuideExactAlarmRequested>(_onExactAlarmRequested);
    on<AlarmGuideNotificationsRequested>(_onNotificationsRequested);
    on<AlarmGuideBatterySettingsRequested>(_onBatterySettingsRequested);
    on<AlarmGuideAutostartConfirmed>(_onAutostartConfirmed);
    on<AlarmGuideTestAlarmScheduled>(_onTestAlarmScheduled);
    on<AlarmGuideFeedbackCleared>(_onFeedbackCleared);
  }

  final AlarmPermissions _permissions;
  final ScheduleTestAlarm _scheduleTestAlarm;

  Future<void> _onRefreshed(
    AlarmGuideRefreshed event,
    Emitter<AlarmGuideState> emit,
  ) async {
    final s = await _permissions.checkStatus();
    emit(state.copyWith(status: s));
  }

  Future<void> _onExactAlarmRequested(
    AlarmGuideExactAlarmRequested event,
    Emitter<AlarmGuideState> emit,
  ) async {
    await _permissions.requestExactAlarm();
    emit(state.copyWith(status: await _permissions.checkStatus()));
  }

  Future<void> _onNotificationsRequested(
    AlarmGuideNotificationsRequested event,
    Emitter<AlarmGuideState> emit,
  ) async {
    await _permissions.requestNotifications();
    emit(state.copyWith(status: await _permissions.checkStatus()));
  }

  Future<void> _onBatterySettingsRequested(
    AlarmGuideBatterySettingsRequested event,
    Emitter<AlarmGuideState> emit,
  ) async {
    await _permissions.openBatterySettings();
    emit(state.copyWith(status: await _permissions.checkStatus()));
  }

  Future<void> _onAutostartConfirmed(
    AlarmGuideAutostartConfirmed event,
    Emitter<AlarmGuideState> emit,
  ) async {
    await _permissions.confirmAutostart();
    emit(state.copyWith(status: await _permissions.checkStatus()));
  }

  Future<void> _onTestAlarmScheduled(
    AlarmGuideTestAlarmScheduled event,
    Emitter<AlarmGuideState> emit,
  ) async {
    await _permissions.ensureForTest();
    await _scheduleTestAlarm();
    emit(
      state.copyWith(
        status: await _permissions.checkStatus(),
        feedback: 'Test alarm set for 1 minute from now',
      ),
    );
  }

  void _onFeedbackCleared(
    AlarmGuideFeedbackCleared event,
    Emitter<AlarmGuideState> emit,
  ) => emit(state.copyWith(clearFeedback: true));
}

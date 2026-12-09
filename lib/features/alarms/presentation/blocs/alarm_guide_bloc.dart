import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/datasources/native_alarm_datasource.dart';
import '../../domain/entities/alarm_settings_data.dart';
import '../../domain/repositories/alarm_permissions.dart';
import '../../domain/usecases/save_alarm_settings.dart';
import '../../domain/usecases/schedule_test_alarm.dart';
import '../../domain/usecases/watch_alarm_settings.dart';
import 'alarm_guide_event.dart';
import 'alarm_guide_state.dart';

class AlarmGuideBloc extends Bloc<AlarmGuideEvent, AlarmGuideState> {
  AlarmGuideBloc(
    this._permissions,
    this._scheduleTestAlarm, {
    WatchAlarmSettings? watchSettings,
    SaveAlarmSettings? saveSettings,
    NativeAlarmApi? nativeApi,
  }) : _watchSettings = watchSettings,
       _saveSettings = saveSettings,
       _nativeApi = nativeApi,
       super(const AlarmGuideState()) {
    on<AlarmGuideStarted>(_onStarted);
    on<AlarmGuideRefreshed>(_onRefreshed);
    on<AlarmGuideExactAlarmRequested>(_onExactAlarmRequested);
    on<AlarmGuideNotificationsRequested>(_onNotificationsRequested);
    on<AlarmGuideFullScreenIntentRequested>(_onFullScreenIntentRequested);
    on<AlarmGuideBatterySettingsRequested>(_onBatterySettingsRequested);
    on<AlarmGuideAutostartConfirmed>(_onAutostartConfirmed);
    on<AlarmGuideTestAlarmScheduled>(_onTestAlarmScheduled);
    on<AlarmGuideFeedbackCleared>(_onFeedbackCleared);
    on<AlarmGuideEnabledToggled>(_onEnabledToggled);
    on<AlarmGuideLeadMinutesChanged>(_onLeadMinutesChanged);
    on<AlarmGuideSnoozeMinutesChanged>(_onSnoozeMinutesChanged);
    on<AlarmGuideRingtoneSelected>(_onRingtoneSelected);
    on<AlarmGuidePreviewToggled>(_onPreviewToggled);
    on<AlarmGuidePreviewStopped>(_onPreviewStopped);
    on<AlarmGuideCustomRingtonePicked>(_onCustomRingtonePicked);
  }

  final AlarmPermissions _permissions;
  final ScheduleTestAlarm _scheduleTestAlarm;
  final WatchAlarmSettings? _watchSettings;
  final SaveAlarmSettings? _saveSettings;
  final NativeAlarmApi? _nativeApi;

  Future<void> _onStarted(
    AlarmGuideStarted event,
    Emitter<AlarmGuideState> emit,
  ) async {
    final s = await _permissions.checkStatus();
    emit(state.copyWith(status: s));
    final watch = _watchSettings;
    if (watch == null) return;
    await emit.forEach<AlarmSettingsData>(
      watch(),
      onData: (settings) => state.copyWith(settings: settings),
    );
  }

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

  Future<void> _onFullScreenIntentRequested(
    AlarmGuideFullScreenIntentRequested event,
    Emitter<AlarmGuideState> emit,
  ) async {
    await _permissions.requestFullScreenIntent();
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

  Future<void> _onEnabledToggled(
    AlarmGuideEnabledToggled event,
    Emitter<AlarmGuideState> emit,
  ) async {
    await _saveSettings?.call(state.settings.copyWith(enabled: event.enabled));
  }

  Future<void> _onLeadMinutesChanged(
    AlarmGuideLeadMinutesChanged event,
    Emitter<AlarmGuideState> emit,
  ) async {
    await _saveSettings?.call(
      state.settings.copyWith(leadMinutes: event.minutes),
    );
  }

  Future<void> _onSnoozeMinutesChanged(
    AlarmGuideSnoozeMinutesChanged event,
    Emitter<AlarmGuideState> emit,
  ) async {
    await _saveSettings?.call(
      state.settings.copyWith(snoozeMinutes: event.minutes),
    );
  }

  Future<void> _onRingtoneSelected(
    AlarmGuideRingtoneSelected event,
    Emitter<AlarmGuideState> emit,
  ) async {
    await _saveSettings?.call(
      state.settings.copyWith(
        ringtoneKey: event.key,
        ringtoneName: event.name,
        ringtoneUri: event.uri,
        clearRingtoneUri: event.uri == null,
      ),
    );
  }

  Future<void> _onPreviewToggled(
    AlarmGuidePreviewToggled event,
    Emitter<AlarmGuideState> emit,
  ) async {
    if (state.previewingKey == event.key) {
      try {
        await _nativeApi?.stopRingtonePreview();
      } catch (_) {}
      emit(state.copyWith(clearPreview: true));
      return;
    }
    emit(state.copyWith(previewingKey: event.key));
    try {
      await _nativeApi?.previewRingtone(
        ringtoneKey: event.key,
        ringtoneUri: event.uri,
      );
    } catch (_) {}
  }

  Future<void> _onPreviewStopped(
    AlarmGuidePreviewStopped event,
    Emitter<AlarmGuideState> emit,
  ) async {
    try {
      await _nativeApi?.stopRingtonePreview();
    } catch (_) {}
    emit(state.copyWith(clearPreview: true));
  }

  Future<void> _onCustomRingtonePicked(
    AlarmGuideCustomRingtonePicked event,
    Emitter<AlarmGuideState> emit,
  ) async {
    try {
      await _nativeApi?.stopRingtonePreview();
      final picked = await _nativeApi?.pickRingtone(
        existingUri: state.settings.ringtoneUri,
      );
      if (picked == null) return;
      final uri = picked['uri'];
      final name = picked['name'] ?? 'Phone ringtone';
      if (uri == null || uri.isEmpty) return;
      await _saveSettings?.call(
        state.settings.copyWith(
          ringtoneKey: 'custom',
          ringtoneName: name,
          ringtoneUri: uri,
        ),
      );
      emit(state.copyWith(clearPreview: true));
    } catch (_) {}
  }

  void _onFeedbackCleared(
    AlarmGuideFeedbackCleared event,
    Emitter<AlarmGuideState> emit,
  ) => emit(state.copyWith(clearFeedback: true));

  @override
  Future<void> close() async {
    try {
      await _nativeApi?.stopRingtonePreview();
    } catch (_) {}
    return super.close();
  }
}

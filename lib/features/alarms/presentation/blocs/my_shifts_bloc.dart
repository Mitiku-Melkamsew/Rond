import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/alarm_settings_data.dart';
import '../../domain/entities/my_shift.dart';
import '../../domain/entities/offline_alarm_override.dart';
import '../../domain/repositories/alarm_permissions.dart';
import '../../domain/repositories/alarm_settings_repository.dart';
import '../../domain/usecases/delete_offline_alarm_override.dart';
import '../../domain/usecases/save_alarm_settings.dart';
import '../../domain/usecases/save_offline_alarm_override.dart';
import '../../domain/usecases/toggle_shift_alarm.dart';
import '../../domain/usecases/watch_alarm_settings.dart';
import '../../domain/usecases/watch_my_shifts.dart';
import 'my_shifts_event.dart';
import 'my_shifts_state.dart';

class MyShiftsBloc extends Bloc<MyShiftsEvent, MyShiftsState> {
  MyShiftsBloc(
    this._watchMyShifts,
    this._watchAlarmSettings,
    this._saveAlarmSettings,
    this._toggleShiftAlarm, {
    AlarmSettingsRepository? settingsRepo,
    SaveOfflineAlarmOverride? saveOverride,
    DeleteOfflineAlarmOverride? deleteOverride,
    AlarmPermissions? alarmPermissions,
  }) : _settingsRepo = settingsRepo,
       _saveOverride = saveOverride,
       _deleteOverride = deleteOverride,
       _alarmPermissions = alarmPermissions,
       super(const MyShiftsState()) {
    on<MyShiftsStarted>(_onStarted);
    on<MyShiftsGlobalToggled>(_onGlobalToggled);
    on<MyShiftsLeadMinutesChanged>(_onLeadMinutesChanged);
    on<MyShiftsShiftAlarmToggled>(_onShiftAlarmToggled);
    on<MyShiftsOfflineAlarmSaved>(_onOfflineSaved);
    on<MyShiftsOfflineAlarmDeleted>(_onOfflineDeleted);
    on<MyShiftsAlarmReadinessChecked>(_onAlarmReadinessChecked);
  }

  final WatchMyShifts _watchMyShifts;
  final WatchAlarmSettings _watchAlarmSettings;
  final SaveAlarmSettings _saveAlarmSettings;
  final ToggleShiftAlarm _toggleShiftAlarm;
  final AlarmSettingsRepository? _settingsRepo;
  final SaveOfflineAlarmOverride? _saveOverride;
  final DeleteOfflineAlarmOverride? _deleteOverride;
  final AlarmPermissions? _alarmPermissions;

  Future<void> _checkAlarmReadiness(Emitter<MyShiftsState> emit) async {
    final perms = _alarmPermissions;
    if (perms == null) return;
    try {
      final status = await perms.checkStatus();
      if (!isClosed) {
        emit(state.copyWith(alarmSetupIncomplete: status.hasIncomplete));
      }
    } catch (_) {}
  }

  Future<void> _onStarted(MyShiftsStarted event, Emitter<MyShiftsState> emit) =>
      Future.wait([
        emit.forEach<List<MyShift>>(
          _watchMyShifts(),
          onData: (shifts) => state.copyWith(loading: false, shifts: shifts),
        ),
        emit.forEach<AlarmSettingsData>(
          _watchAlarmSettings(),
          onData: (settings) => state.copyWith(settings: settings),
        ),
        if (_settingsRepo != null)
          emit.forEach<List<OfflineAlarmOverride>>(
            _settingsRepo.watchOverrides(),
            onData: (overrides) => state.copyWith(overrides: overrides),
          ),
        _checkAlarmReadiness(emit),
      ]);

  Future<void> _onGlobalToggled(
    MyShiftsGlobalToggled event,
    Emitter<MyShiftsState> emit,
  ) async {
    final s = state.settings;
    if (s == null) return;
    await _saveAlarmSettings(s.copyWith(enabled: event.enabled));
  }

  Future<void> _onLeadMinutesChanged(
    MyShiftsLeadMinutesChanged event,
    Emitter<MyShiftsState> emit,
  ) async {
    final s = state.settings;
    if (s == null) return;
    await _saveAlarmSettings(s.copyWith(leadMinutes: event.minutes));
  }

  Future<void> _onShiftAlarmToggled(
    MyShiftsShiftAlarmToggled event,
    Emitter<MyShiftsState> emit,
  ) => _toggleShiftAlarm(event.shiftId, on: event.on);

  Future<void> _onOfflineSaved(
    MyShiftsOfflineAlarmSaved event,
    Emitter<MyShiftsState> emit,
  ) async {
    await _saveOverride?.call(event.item);
  }

  Future<void> _onOfflineDeleted(
    MyShiftsOfflineAlarmDeleted event,
    Emitter<MyShiftsState> emit,
  ) async {
    await _deleteOverride?.call(event.id);
  }

  Future<void> _onAlarmReadinessChecked(
    MyShiftsAlarmReadinessChecked event,
    Emitter<MyShiftsState> emit,
  ) => _checkAlarmReadiness(emit);
}

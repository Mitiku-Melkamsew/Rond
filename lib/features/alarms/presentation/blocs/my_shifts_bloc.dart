import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../places/domain/entities/guard_home_data.dart';
import '../../../places/domain/usecases/watch_guard_home.dart';
import '../../../sync/domain/entities/shift_change.dart';
import '../../../sync/domain/repositories/sync_repository.dart';
import '../../domain/entities/alarm_settings_data.dart';
import '../../domain/entities/my_shift.dart';
import '../../domain/repositories/alarm_permissions.dart';
import '../../domain/usecases/save_alarm_settings.dart';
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
    AlarmPermissions? alarmPermissions,
    SyncRepository? syncRepo,
    WatchGuardHome? watchGuardHome,
  }) : _alarmPermissions = alarmPermissions,
       _syncRepo = syncRepo,
       _watchGuardHome = watchGuardHome,
       super(const MyShiftsState()) {
    on<MyShiftsStarted>(_onStarted);
    on<MyShiftsGlobalToggled>(_onGlobalToggled);
    on<MyShiftsLeadMinutesChanged>(_onLeadMinutesChanged);
    on<MyShiftsShiftAlarmToggled>(_onShiftAlarmToggled);
    on<MyShiftsAlarmReadinessChecked>(_onAlarmReadinessChecked);
    on<MyShiftsChangesSeen>(_onChangesSeen);
  }

  final WatchMyShifts _watchMyShifts;
  final WatchAlarmSettings _watchAlarmSettings;
  final SaveAlarmSettings _saveAlarmSettings;
  final ToggleShiftAlarm _toggleShiftAlarm;
  final AlarmPermissions? _alarmPermissions;
  final SyncRepository? _syncRepo;
  final WatchGuardHome? _watchGuardHome;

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
        if (_syncRepo != null)
          emit.forEach<List<ShiftChange>>(
            _syncRepo.watchShiftChanges(),
            onData: (changes) => state.copyWith(
              shiftChanges: [
                for (final c in changes)
                  if (c.forMe) c,
              ],
            ),
          ),
        if (_watchGuardHome != null)
          emit.forEach<GuardHomeData>(
            _watchGuardHome(),
            onData: (home) => state.copyWith(coordinator: home.coordinator),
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

  Future<void> _onAlarmReadinessChecked(
    MyShiftsAlarmReadinessChecked event,
    Emitter<MyShiftsState> emit,
  ) => _checkAlarmReadiness(emit);

  Future<void> _onChangesSeen(
    MyShiftsChangesSeen event,
    Emitter<MyShiftsState> emit,
  ) async {
    await _syncRepo?.markShiftChangesSeen(forMe: true);
  }
}

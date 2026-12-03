import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../alarms/domain/repositories/alarm_permissions.dart';
import '../../../alarms/domain/repositories/alarm_settings_repository.dart';
import '../../../alarms/domain/usecases/save_alarm_settings.dart';
import '../../../alarms/domain/usecases/toggle_shift_alarm.dart';
import '../../domain/entities/guard_home_data.dart';
import '../../domain/entities/place_duty.dart';
import '../../domain/usecases/watch_guard_home.dart';
import '../../domain/usecases/watch_place_duties.dart';
import 'places_event.dart';
import 'places_state.dart';

class PlacesBloc extends Bloc<PlacesEvent, PlacesState> {
  PlacesBloc(
    this._watchPlaceDuties,
    this._watchGuardHome, {
    SaveAlarmSettings? saveAlarmSettings,
    ToggleShiftAlarm? toggleShiftAlarm,
    AlarmSettingsRepository? settingsRepo,
    AlarmPermissions? alarmPermissions,
  }) : _saveAlarmSettings = saveAlarmSettings,
       _toggleShiftAlarm = toggleShiftAlarm,
       _settingsRepo = settingsRepo,
       _alarmPermissions = alarmPermissions,
       super(const PlacesState()) {
    on<PlacesStarted>(_onStarted);
    on<PlacesAlarmTurnedOn>(_onAlarmTurnedOn);
    on<PlacesAlarmReadinessChecked>(_onAlarmReadinessChecked);
  }

  final WatchPlaceDuties _watchPlaceDuties;
  final WatchGuardHome _watchGuardHome;
  final SaveAlarmSettings? _saveAlarmSettings;
  final ToggleShiftAlarm? _toggleShiftAlarm;
  final AlarmSettingsRepository? _settingsRepo;
  final AlarmPermissions? _alarmPermissions;

  Future<void> _checkAlarmReadiness(Emitter<PlacesState> emit) async {
    final perms = _alarmPermissions;
    if (perms == null) return;
    try {
      final status = await perms.checkStatus();
      if (!isClosed) {
        emit(state.copyWith(alarmSetupIncomplete: status.hasIncomplete));
      }
    } catch (_) {}
  }

  Future<void> _onStarted(PlacesStarted event, Emitter<PlacesState> emit) =>
      Future.wait([
        emit.forEach<List<PlaceDuty>>(
          _watchPlaceDuties(),
          onData: (places) => state.copyWith(loading: false, places: places),
        ),
        emit.forEach<GuardHomeData>(
          _watchGuardHome(),
          onData: (home) => state.copyWith(guardHome: home),
        ),
        _checkAlarmReadiness(emit),
      ]);

  Future<void> _onAlarmReadinessChecked(
    PlacesAlarmReadinessChecked event,
    Emitter<PlacesState> emit,
  ) => _checkAlarmReadiness(emit);

  Future<void> _onAlarmTurnedOn(
    PlacesAlarmTurnedOn event,
    Emitter<PlacesState> emit,
  ) async {
    final save = _saveAlarmSettings;
    final repo = _settingsRepo;
    if (state.guardHome?.alarmsEnabled == false &&
        save != null &&
        repo != null) {
      final current = await repo.watch().first;
      await save(current.copyWith(enabled: true));
    }
    final shiftId = event.shiftId;
    if (shiftId != null) {
      await _toggleShiftAlarm?.call(shiftId, on: true);
    }
  }
}

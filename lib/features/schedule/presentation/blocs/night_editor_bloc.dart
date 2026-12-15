import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/result/result.dart';
import '../../../../core/time/community_time.dart';
import '../../../../core/time/time_formatter.dart';
import '../../../../core/util/run_action.dart';
import '../../domain/entities/night_rotation_planner.dart';
import '../../domain/entities/night_view.dart';
import '../../domain/usecases/apply_night_schedule.dart';
import '../../domain/usecases/watch_night_editor_data.dart';
import 'night_editor_event.dart';
import 'night_editor_state.dart';

class NightEditorBloc extends Bloc<NightEditorEvent, NightEditorState> {
  NightEditorBloc(
    this._watch,
    this._planner,
    this._apply,
    this._nights,
    this._time, {
    required String placeId,
    required DateTime night,
  }) : super(NightEditorState(placeId: placeId, night: night)) {
    on<NightEditorStarted>(_onStarted);
    on<NightEditorBoundaryDragged>(_onBoundaryDragged);
    on<NightEditorBoundaryPicked>(_onBoundaryPicked);
    on<NightEditorResetRequested>(_onReset);
    on<NightEditorGuardToggled>(_onGuardToggled);
    on<NightEditorShiftAdded>(_onAdded);
    on<NightEditorShiftRemoved>(_onRemoved);
    on<NightEditorSaved>(_onSaved);
  }

  final WatchNightEditorData _watch;
  final NightRotationPlanner _planner;
  final ApplyNightSchedule _apply;
  final NightViewBuilder _nights;
  final CommunityTime _time;

  Future<void> _onStarted(
    NightEditorStarted event,
    Emitter<NightEditorState> emit,
  ) => emit.forEach<NightEditorData?>(
    _watch(event.placeId),
    onData: (d) {
      if (d == null) {
        return state.copyWith(loading: false, error: 'Place not found');
      }
      if (!state.initialized) {
        final nightShifts = [
          for (final s in d.placeShifts)
            if (_nights.nightOf(s.start) == state.night) s,
        ];
        final drafts = _planner.seedDrafts(
          nightShifts: nightShifts,
          slots: d.slots,
        );
        return state.copyWith(
          loading: false,
          initialized: true,
          data: d,
          drafts: drafts,
          initialDrafts: List<NightShiftDraft>.of(drafts),
          conflictWarnings: _conflicts(d, drafts),
          clearError: true,
        );
      }
      return state.copyWith(
        loading: false,
        data: d,
        conflictWarnings: _conflicts(d, state.drafts),
      );
    },
    onError: (e, _) => state.copyWith(loading: false, error: '$e'),
  );

  List<String> _conflicts(NightEditorData d, List<NightShiftDraft> drafts) {
    if (drafts.isEmpty) return const [];
    final projected = _planner.build(
      fromNight: state.night,
      drafts: drafts,
      applyForward: false,
    );
    final raw = _planner.findCrossPlaceConflicts(
      placeId: state.placeId,
      projected: projected,
      allShifts: d.allShifts,
    );
    if (raw.isEmpty) return const [];
    final users = {for (final u in d.allUsers) u.id: u.displayName};
    final out = <String>[];
    for (final c in raw) {
      final who = users[c.guardId] ?? 'Guard';
      final where = d.placeNames[c.otherShift.placeId] ?? 'another place';
      final when =
          '${TimeFormatter.time(_time.toLocal(c.otherShift.start))}–${TimeFormatter.time(_time.toLocal(c.otherShift.end))}';
      out.add('$who is already at $where ($when)');
    }
    return out.toSet().toList();
  }

  void _emitDrafts(
    Emitter<NightEditorState> emit,
    List<NightShiftDraft> drafts,
  ) {
    final d = state.data;
    emit(
      state.copyWith(
        drafts: drafts,
        conflictWarnings: d == null ? const [] : _conflicts(d, drafts),
        clearError: true,
      ),
    );
  }

  int _boundaryMinutes(int boundary) {
    final drafts = state.drafts;
    if (boundary >= drafts.length) {
      final last = drafts.last;
      return last.startDayOffset * 1440 +
          last.startTime.inMinutes +
          last.durationMinutes;
    }
    final d = drafts[boundary];
    return d.startDayOffset * 1440 + d.startTime.inMinutes;
  }

  void _moveBoundary(
    Emitter<NightEditorState> emit,
    int boundary,
    int minutes,
  ) {
    _emitDrafts(
      emit,
      _planner.moveBoundary(
        current: state.drafts,
        boundary: boundary,
        newMinutes: minutes,
      ),
    );
  }

  void _onBoundaryDragged(
    NightEditorBoundaryDragged event,
    Emitter<NightEditorState> emit,
  ) {
    if (state.drafts.isEmpty || event.deltaMinutes == 0) return;
    _moveBoundary(
      emit,
      event.boundary,
      _boundaryMinutes(event.boundary) + event.deltaMinutes,
    );
  }

  void _onBoundaryPicked(
    NightEditorBoundaryPicked event,
    Emitter<NightEditorState> emit,
  ) {
    if (state.drafts.isEmpty) return;
    final t = event.time;
    final minutes = t.hour * 60 + t.minute;
    // Times before noon belong to the next morning.
    _moveBoundary(emit, event.boundary, t.hour < 12 ? minutes + 1440 : minutes);
  }

  void _onReset(
    NightEditorResetRequested event,
    Emitter<NightEditorState> emit,
  ) {
    if (state.initialDrafts.isEmpty) return;
    _emitDrafts(emit, List<NightShiftDraft>.of(state.initialDrafts));
  }

  void _onGuardToggled(
    NightEditorGuardToggled event,
    Emitter<NightEditorState> emit,
  ) {
    if (event.index < 0 || event.index >= state.drafts.length) return;
    final list = [...state.drafts];
    final cur = list[event.index];
    final ids = [...cur.guardIds];
    if (ids.contains(event.guardId)) {
      ids.remove(event.guardId);
    } else {
      if (ids.length >= 3) return;
      ids.add(event.guardId);
      for (var i = 0; i < list.length; i++) {
        if (i == event.index || !list[i].guardIds.contains(event.guardId)) {
          continue;
        }
        list[i] = list[i].copyWith(
          guardIds: list[i].guardIds
              .where((id) => id != event.guardId)
              .toList(),
        );
      }
    }
    list[event.index] = cur.copyWith(guardIds: ids);
    _emitDrafts(emit, list);
  }

  void _onAdded(NightEditorShiftAdded event, Emitter<NightEditorState> emit) {
    if (state.drafts.isEmpty) return;
    _emitDrafts(emit, _planner.appendShift(state.drafts));
  }

  void _onRemoved(
    NightEditorShiftRemoved event,
    Emitter<NightEditorState> emit,
  ) {
    if (state.drafts.length <= 1) return;
    _emitDrafts(emit, _planner.removeShift(state.drafts, event.index));
  }

  Future<void> _onSaved(
    NightEditorSaved event,
    Emitter<NightEditorState> emit,
  ) async {
    if (state.saving) return;
    emit(state.copyWith(saving: true, clearError: true));
    final res = await _apply(
      placeId: state.placeId,
      night: state.night,
      drafts: state.drafts,
      applyForward: event.applyForward,
    );
    switch (res) {
      case Ok<void>():
        emit(state.copyWith(saving: false, saved: true));
      case Err<void>(:final failure):
        emit(state.copyWith(saving: false, error: failureText(failure)));
    }
  }
}

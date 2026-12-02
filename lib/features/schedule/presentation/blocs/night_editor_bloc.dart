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
    on<NightEditorSplitEquallyRequested>(_onSplit);
    on<NightEditorShiftStartPicked>(_onStartPicked);
    on<NightEditorShiftEndPicked>(_onEndPicked);
    on<NightEditorGuardToggled>(_onGuardToggled);
    on<NightEditorShiftMoved>(_onMoved);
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

  void _onSplit(
    NightEditorSplitEquallyRequested event,
    Emitter<NightEditorState> emit,
  ) {
    _emitDrafts(
      emit,
      _planner.splitEqually(current: state.drafts, count: event.count),
    );
  }

  void _onStartPicked(
    NightEditorShiftStartPicked event,
    Emitter<NightEditorState> emit,
  ) {
    final list = [...state.drafts];
    final cur = list[event.index];
    final t = event.time;
    list[event.index] = cur.copyWith(
      slotId: () => null,
      startTime: Duration(hours: t.hour, minutes: t.minute),
      startDayOffset: t.hour < 12 ? 1 : 0,
    );
    _emitDrafts(emit, list);
  }

  void _onEndPicked(
    NightEditorShiftEndPicked event,
    Emitter<NightEditorState> emit,
  ) {
    final list = [...state.drafts];
    final cur = list[event.index];
    final startMin = cur.startTime.inMinutes;
    final endMin = event.time.hour * 60 + event.time.minute;
    var diff = endMin - startMin;
    if (diff <= 0) diff += 1440;
    list[event.index] = cur.copyWith(
      slotId: () => null,
      durationMinutes: diff.clamp(1, 1440),
    );
    _emitDrafts(emit, list);
  }

  void _onGuardToggled(
    NightEditorGuardToggled event,
    Emitter<NightEditorState> emit,
  ) {
    final list = [...state.drafts];
    final cur = list[event.index];
    final ids = [...cur.guardIds];
    if (ids.contains(event.guardId)) {
      ids.remove(event.guardId);
    } else {
      ids.add(event.guardId);
    }
    list[event.index] = cur.copyWith(guardIds: ids);
    _emitDrafts(emit, list);
  }

  void _onMoved(NightEditorShiftMoved event, Emitter<NightEditorState> emit) {
    final list = [...state.drafts];
    if (event.newIndex < 0 || event.newIndex >= list.length) return;
    final a = list[event.oldIndex];
    final b = list[event.newIndex];
    // Swap guard assignments so rotation order & groupings adjust cleanly.
    list[event.oldIndex] = a.copyWith(guardIds: b.guardIds);
    list[event.newIndex] = b.copyWith(guardIds: a.guardIds);
    _emitDrafts(emit, list);
  }

  void _onAdded(NightEditorShiftAdded event, Emitter<NightEditorState> emit) {
    final list = [...state.drafts];
    final last = list.lastOrNull;
    final startMin = last == null
        ? 18 * 60
        : (last.startDayOffset * 1440 +
              last.startTime.inMinutes +
              last.durationMinutes);
    final mod = startMin % 1440;
    list.add(
      NightShiftDraft(
        slotId: null,
        startTime: Duration(hours: mod ~/ 60, minutes: mod % 60),
        startDayOffset: mod < 720 ? 1 : 0,
        durationMinutes: last?.durationMinutes ?? 120,
        guardIds: const [],
      ),
    );
    _emitDrafts(emit, list);
  }

  void _onRemoved(
    NightEditorShiftRemoved event,
    Emitter<NightEditorState> emit,
  ) {
    if (state.drafts.length <= 1) return;
    final list = [...state.drafts]..removeAt(event.index);
    _emitDrafts(emit, list);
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

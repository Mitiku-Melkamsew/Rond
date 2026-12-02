import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/clock/clock.dart';
import '../../../../core/result/result.dart';
import '../../../../core/text/name_casing.dart';
import '../../../../core/time/community_time.dart';
import '../../../../core/util/run_action.dart';
import '../../domain/entities/affected_guard.dart';
import '../../domain/entities/overlap.dart';
import '../../domain/entities/schedule_data.dart';
import '../../domain/entities/shift.dart';
import '../../domain/usecases/save_shift.dart';
import '../../domain/usecases/watch_edit_shift_data.dart';
import 'edit_shift_event.dart';
import 'edit_shift_state.dart';

/// Quick replace / undo guard assignments on a shift.
class EditShiftBloc extends Bloc<EditShiftEvent, EditShiftState> {
  EditShiftBloc(
    this._watch,
    this._save,
    this._overlap,
    this._affected,
    this._time,
    this._clock,
  ) : super(const EditShiftState()) {
    on<EditShiftStarted>(_onStarted);
    on<EditShiftSaved>(_onSaved);
    on<EditShiftQuickReplaced>(_onQuickReplaced);
    on<EditShiftGuardsRestored>(_onRestored);
  }

  final WatchEditShiftData _watch;
  final SaveShift _save;
  final OverlapChecker _overlap;
  final AffectedGuardsCalculator _affected;
  final CommunityTime _time;
  final Clock _clock;

  Future<void> _onStarted(
    EditShiftStarted event,
    Emitter<EditShiftState> emit,
  ) {
    emit(state.copyWith(shiftId: event.shiftId));
    return emit.forEach<EditShiftData>(
      _watch(event.shiftId),
      onData: (d) {
        final ended = d.shift != null && !d.shift!.end.isAfter(_clock.now());
        if (!state.initialized && d.shift != null) {
          return state.copyWith(
            loading: false,
            data: d,
            start: d.shift!.start,
            end: d.shift!.end,
            guardIds: d.shift!.guardIds,
            readOnly: ended,
            initialized: true,
            conflicts: _conflicts(
              event.shiftId,
              d,
              d.shift!.start,
              d.shift!.end,
              d.shift!.guardIds,
            ),
          );
        }
        return state.copyWith(
          loading: false,
          data: d,
          readOnly: ended,
          conflicts: state.start == null
              ? null
              : _conflicts(
                  event.shiftId,
                  d,
                  state.start!,
                  state.end!,
                  state.guardIds,
                ),
        );
      },
      onError: (e, _) => state.copyWith(loading: false, error: '$e'),
    );
  }

  Map<String, List<Shift>> _conflicts(
    String shiftId,
    EditShiftData d,
    DateTime start,
    DateTime end,
    List<String> guards,
  ) => {
    for (final g in guards)
      if (_overlap
          .conflictsWith(
            allShifts: d.allShifts,
            guardId: g,
            start: start,
            end: end,
            ignoreShiftId: shiftId,
          )
          .isNotEmpty)
        g: _overlap.conflictsWith(
          allShifts: d.allShifts,
          guardId: g,
          start: start,
          end: end,
          ignoreShiftId: shiftId,
        ),
  };

  Future<void> _onSaved(
    EditShiftSaved event,
    Emitter<EditShiftState> emit,
  ) async {
    final d = state.data;
    final original = d?.shift;
    if (d == null || original == null || state.saving || state.readOnly) return;
    emit(state.copyWith(saving: true, clearError: true));
    final result = await _save(
      shiftId: state.shiftId,
      start: state.start!,
      end: state.end!,
      guardIds: state.guardIds,
    );
    if (result is Err<void>) {
      emit(state.copyWith(saving: false, error: failureText(result.failure)));
      return;
    }
    final edited = Shift(
      id: original.id,
      placeId: original.placeId,
      slotId: original.slotId,
      start: state.start!,
      end: state.end!,
      source: ShiftSource.manual,
      guardIds: state.guardIds,
    );
    final users = {for (final u in d.users) u.id: u};
    final place = NameCasing.titleCase(d.placeNames[original.placeId] ?? '');
    final rows = summarizeAffectedRows(
      items: _affected.compute([original], [edited], _clock.now()),
      shiftById: (id) => id == edited.id ? edited : original,
      userById: (id) => users[id],
      placeNameFor: (_) => place,
      time: _time,
    );
    emit(state.copyWith(saving: false, affected: rows));
  }

  Future<void> _onQuickReplaced(
    EditShiftQuickReplaced event,
    Emitter<EditShiftState> emit,
  ) async {
    final original = state.data?.shift;
    if (original == null || state.saving || state.readOnly) return;
    final nextGuards = [...state.guardIds];
    if (event.removeGuardId != null) {
      nextGuards.remove(event.removeGuardId);
    }
    if (event.addGuardId != null && !nextGuards.contains(event.addGuardId)) {
      nextGuards.add(event.addGuardId!);
    }
    emit(state.copyWith(guardIds: nextGuards, clearError: true));
    await _onSaved(const EditShiftSaved(), emit);
  }

  Future<void> _onRestored(
    EditShiftGuardsRestored event,
    Emitter<EditShiftState> emit,
  ) async {
    final original = state.data?.shift;
    if (original == null || state.saving || state.readOnly) return;
    emit(state.copyWith(saving: true, clearError: true));
    final result = await _save(
      shiftId: state.shiftId,
      start: state.start!,
      end: state.end!,
      guardIds: event.guardIds,
    );
    if (result is Err<void>) {
      emit(state.copyWith(saving: false, error: failureText(result.failure)));
      return;
    }
    emit(state.copyWith(saving: false, guardIds: event.guardIds));
  }
}

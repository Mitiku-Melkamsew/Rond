import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/clock/clock.dart';
import '../../../../core/result/result.dart';
import '../../../../core/time/community_time.dart';
import '../../../../core/util/run_action.dart';
import '../../domain/entities/affected_guard.dart';
import '../../domain/entities/night_view.dart';
import '../../domain/entities/rotation_preview.dart';
import '../../domain/entities/shift.dart';
import '../../domain/usecases/apply_rotation.dart';
import '../../domain/usecases/preview_rotation.dart';
import 'rotation_preview_event.dart';
import 'rotation_preview_state.dart';

/// ROT-1, AFF-1: compute first, save only when confirmed, then show affected guards.
class RotationPreviewBloc
    extends Bloc<RotationPreviewEvent, RotationPreviewState> {
  RotationPreviewBloc(
    this._preview,
    this._apply,
    this._affected,
    this._nights,
    this._time,
    this._clock,
  ) : super(const RotationPreviewState()) {
    on<RotationPreviewStarted>(_onStarted);
    on<RotationPreviewApplied>(_onApplied);
  }

  final PreviewRotation _preview;
  final ApplyRotation _apply;
  final AffectedGuardsCalculator _affected;
  final NightViewBuilder _nights;
  final CommunityTime _time;
  final Clock _clock;

  Future<void> _onStarted(
    RotationPreviewStarted event,
    Emitter<RotationPreviewState> emit,
  ) async {
    emit(RotationPreviewState(placeId: event.placeId, loading: true));
    final r = await _preview(
      event.placeId,
      initialSlotIndexByGuard: event.initialLineup,
    );
    switch (r) {
      case Ok<RotationPreview>(:final value):
        emit(
          RotationPreviewState(
            placeId: event.placeId,
            loading: false,
            preview: value,
          ),
        );
      case Err<RotationPreview>(:final failure):
        emit(
          RotationPreviewState(
            placeId: event.placeId,
            loading: false,
            error: failureText(failure),
          ),
        );
    }
  }

  Future<void> _onApplied(
    RotationPreviewApplied event,
    Emitter<RotationPreviewState> emit,
  ) async {
    final p = state.preview;
    if (p == null || state.applying) return;
    emit(
      RotationPreviewState(
        placeId: state.placeId,
        loading: false,
        preview: p,
        applying: true,
      ),
    );
    final r = await _apply(state.placeId, p);
    if (r is Err<void>) {
      emit(
        RotationPreviewState(
          placeId: state.placeId,
          loading: false,
          preview: p,
          error: failureText(r.failure),
        ),
      );
      return;
    }

    final now = _clock.now();
    final before = [
      for (final s in p.beforeShifts)
        if (s.source == ShiftSource.generated &&
            !s.start.isBefore(p.from) &&
            s.start.isBefore(p.to) &&
            s.end.isAfter(now))
          s,
    ];
    final beforeBySlotNight = {
      for (final s in before)
        if (s.slotId != null)
          '${s.slotId}|${_nights.nightOf(s.start).toIso8601String()}': s,
    };
    final manualSlotNights = {
      for (final s in p.beforeShifts)
        if (s.source == ShiftSource.manual && s.slotId != null)
          '${s.slotId}|${_nights.nightOf(s.start).toIso8601String()}',
    };
    final after = <Shift>[
      for (final g in p.shifts)
        if (!manualSlotNights.contains(
          '${g.slotId}|${_nights.nightOf(g.start).toIso8601String()}',
        ))
          Shift(
            id:
                beforeBySlotNight['${g.slotId}|${_nights.nightOf(g.start).toIso8601String()}']
                    ?.id ??
                'new:${g.slotId}:${_nights.nightOf(g.start).toIso8601String()}',
            placeId: state.placeId,
            slotId: g.slotId,
            start: g.start,
            end: g.end,
            source: ShiftSource.generated,
            guardIds: g.guardIds,
          ),
    ];
    final shiftById = {
      for (final s in before) s.id: s,
      for (final s in after) s.id: s,
    };
    final rows = summarizeAffectedRows(
      items: _affected.compute(before, after, now),
      shiftById: (id) => shiftById[id],
      userById: (id) => p.usersById[id],
      placeNameFor: (_) => p.placeName,
      time: _time,
    );
    emit(
      RotationPreviewState(
        placeId: state.placeId,
        loading: false,
        preview: p,
        affected: rows,
      ),
    );
  }
}

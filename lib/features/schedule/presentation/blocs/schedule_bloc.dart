import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/clock/clock.dart';
import '../../../../core/result/result.dart';
import '../../../../core/util/run_action.dart';
import '../../domain/entities/night_view.dart';
import '../../domain/entities/schedule_data.dart';
import '../../domain/entities/time_range.dart';
import '../../domain/usecases/reset_to_default_schedule.dart';
import '../../domain/usecases/watch_schedule_data.dart';
import 'schedule_event.dart';
import 'schedule_state.dart';

/// SHF-1: one night of one place at a time, with 30-day uncovered-time warnings (SHF-7).
class ScheduleBloc extends Bloc<ScheduleEvent, ScheduleState> {
  ScheduleBloc(this._watch, this._builder, this._clock, [this._resetToDefault])
    : super(ScheduleState(night: _builder.nightOf(_clock.now()))) {
    on<ScheduleStarted>(_onStarted);
    on<ScheduleDaysMoved>(_onDaysMoved);
    on<ScheduleTodayRequested>(_onTodayRequested);
    on<ScheduleNightSelected>(_onNightSelected);
    on<ScheduleNightResetRequested>(_onResetRequested);
  }

  final WatchScheduleData _watch;
  final NightViewBuilder _builder;
  final Clock _clock;
  final ResetToDefaultSchedule? _resetToDefault;

  Future<void> _onStarted(ScheduleStarted event, Emitter<ScheduleState> emit) {
    final initial = event.initialNight == null
        ? null
        : DateTime.utc(
            event.initialNight!.year,
            event.initialNight!.month,
            event.initialNight!.day,
          );
    if (initial != null) {
      emit(
        ScheduleState(
          night: initial,
          loading: state.loading,
          place: state.place,
          view: state.view,
          hasSlots: state.hasSlots,
          upcomingUncovered: state.upcomingUncovered,
          ungeneratedNights: state.ungeneratedNights,
          data: state.data,
          userNavigated: true,
          resetting: state.resetting,
          feedback: state.feedback,
          error: state.error,
        ),
      );
    }
    return emit.forEach<ScheduleData?>(
      _watch(event.placeId),
      onData: (d) {
        if (d == null) return state;
        final firstLoad = state.data == null;
        final night = (firstLoad && !state.userNavigated)
            ? (initial ?? _builder.activeOrUpcomingNight(_clock.now(), d.slots))
            : state.night;
        return _buildState(
          d: d,
          night: night,
          userNavigated: state.userNavigated,
        );
      },
      onError: (e, _) =>
          ScheduleState(night: state.night, loading: false, error: '$e'),
    );
  }

  void _onDaysMoved(ScheduleDaysMoved event, Emitter<ScheduleState> emit) {
    final target = DateTime.utc(
      state.night.year,
      state.night.month,
      state.night.day + event.days,
    );
    add(ScheduleNightSelected(target));
  }

  void _onTodayRequested(
    ScheduleTodayRequested event,
    Emitter<ScheduleState> emit,
  ) {
    final d = state.data;
    final night = d == null
        ? _builder.nightOf(_clock.now())
        : _builder.activeOrUpcomingNight(_clock.now(), d.slots);
    add(ScheduleNightSelected(night));
  }

  void _onNightSelected(
    ScheduleNightSelected event,
    Emitter<ScheduleState> emit,
  ) {
    final night = DateTime.utc(
      event.night.year,
      event.night.month,
      event.night.day,
    );
    final d = state.data;
    if (d == null) {
      emit(
        ScheduleState(
          night: night,
          loading: state.loading,
          place: state.place,
          view: state.view,
          hasSlots: state.hasSlots,
          upcomingUncovered: state.upcomingUncovered,
          ungeneratedNights: state.ungeneratedNights,
          userNavigated: true,
          error: state.error,
        ),
      );
      return;
    }
    emit(_buildState(d: d, night: night, userNavigated: true));
  }

  Future<void> _onResetRequested(
    ScheduleNightResetRequested event,
    Emitter<ScheduleState> emit,
  ) async {
    final reset = _resetToDefault;
    if (reset == null || state.resetting) return;
    emit(_copyMeta(resetting: true, feedback: null));
    final r = await reset(placeId: event.placeId, fromNight: event.fromNight);
    final msg = switch (r) {
      Ok<void>() => 'Schedule reset to default',
      Err<void>(:final failure) => failureText(failure),
    };
    emit(_copyMeta(resetting: false, feedback: msg));
  }

  ScheduleState _copyMeta({
    required bool resetting,
    required String? feedback,
  }) => ScheduleState(
    night: state.night,
    loading: state.loading,
    place: state.place,
    view: state.view,
    hasSlots: state.hasSlots,
    upcomingUncovered: state.upcomingUncovered,
    ungeneratedNights: state.ungeneratedNights,
    data: state.data,
    userNavigated: state.userNavigated,
    resetting: resetting,
    feedback: feedback,
    error: state.error,
  );

  ScheduleState _buildState({
    required ScheduleData d,
    required DateTime night,
    required bool userNavigated,
  }) {
    final now = _clock.now();
    final today = _builder.activeOrUpcomingNight(now, d.slots);
    final notices = <UncoveredNotice>[];
    var ungenerated = 0;
    if (d.slots.isNotEmpty) {
      for (var i = 0; i < 30; i++) {
        final n = DateTime.utc(today.year, today.month, today.day + i);
        final nv = _builder.build(
          night: n,
          slots: d.slots,
          shifts: d.shifts,
          users: d.users,
        );
        if (nv.shifts.isEmpty) {
          ungenerated++;
          continue;
        }
        for (final gap in nv.uncovered) {
          if (!gap.end.isAfter(now)) continue;
          final affected =
              nv.shifts
                  .where((v) => !v.shift.start.isAfter(gap.start))
                  .lastOrNull ??
              nv.shifts.firstOrNull;
          notices.add(
            UncoveredNotice(night: n, range: gap, shiftId: affected?.shift.id),
          );
        }
      }
    }
    final rawView = _builder.build(
      night: night,
      slots: d.slots,
      shifts: d.shifts,
      users: d.users,
    );
    final activeUncovered = rawView.shifts.isEmpty
        ? const <TimeRange>[]
        : [
            for (final gap in rawView.uncovered)
              if (gap.end.isAfter(now)) gap,
          ];
    return ScheduleState(
      night: night,
      loading: false,
      place: d.place,
      hasSlots: d.slots.isNotEmpty,
      data: d,
      userNavigated: userNavigated,
      view: NightView(
        night: rawView.night,
        shifts: rawView.shifts,
        uncovered: activeUncovered,
      ),
      upcomingUncovered: notices,
      ungeneratedNights: ungenerated,
    );
  }
}

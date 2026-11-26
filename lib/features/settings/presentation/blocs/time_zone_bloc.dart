import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/result/result.dart';
import '../../../../core/util/run_action.dart';
import '../../domain/usecases/set_time_zone.dart';
import '../../domain/usecases/watch_time_zone.dart';
import 'time_zone_event.dart';
import 'time_zone_state.dart';

class TimeZoneBloc extends Bloc<TimeZoneEvent, TimeZoneState> {
  TimeZoneBloc(this._watchTimeZone, this._setTimeZone)
    : super(const TimeZoneState()) {
    on<TimeZoneStarted>(_onStarted);
    on<TimeZoneSubmitted>(_onSubmitted);
  }

  final WatchTimeZone _watchTimeZone;
  final SetTimeZone _setTimeZone;

  Future<void> _onStarted(TimeZoneStarted event, Emitter<TimeZoneState> emit) =>
      emit.forEach<String>(
        _watchTimeZone(),
        onData: (zone) => state.copyWith(loading: false, zone: zone),
      );

  Future<void> _onSubmitted(
    TimeZoneSubmitted event,
    Emitter<TimeZoneState> emit,
  ) async {
    if (state.busy) return;
    emit(state.copyWith(busy: true, clearError: true, done: false));
    final res = await _setTimeZone(event.zoneName);
    switch (res) {
      case Ok<void>():
        emit(state.copyWith(busy: false, done: true));
      case Err<void>(:final failure):
        emit(state.copyWith(busy: false, error: failureText(failure)));
    }
  }
}

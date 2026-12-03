import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/tonight_timeline_entry.dart';
import '../../domain/usecases/watch_tonight_timeline.dart';
import 'tonight_timeline_event.dart';
import 'tonight_timeline_state.dart';

class TonightTimelineBloc
    extends Bloc<TonightTimelineEvent, TonightTimelineState> {
  TonightTimelineBloc(this._watch) : super(const TonightTimelineState()) {
    on<TonightTimelineStarted>(_onStarted);
  }

  final WatchTonightTimeline _watch;

  Future<void> _onStarted(
    TonightTimelineStarted event,
    Emitter<TonightTimelineState> emit,
  ) => emit.forEach<List<TonightTimelineEntry>>(
    _watch(),
    onData: (entries) => TonightTimelineState(loading: false, entries: entries),
  );
}

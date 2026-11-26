import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/guard_home_data.dart';
import '../../domain/entities/place_duty.dart';
import '../../domain/usecases/watch_guard_home.dart';
import '../../domain/usecases/watch_place_duties.dart';
import 'places_event.dart';
import 'places_state.dart';

class PlacesBloc extends Bloc<PlacesEvent, PlacesState> {
  PlacesBloc(this._watchPlaceDuties, this._watchGuardHome)
    : super(const PlacesState()) {
    on<PlacesStarted>(_onStarted);
  }

  final WatchPlaceDuties _watchPlaceDuties;
  final WatchGuardHome _watchGuardHome;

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
      ]);
}

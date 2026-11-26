import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/result/result.dart';
import '../../../../core/util/run_action.dart';
import '../../domain/entities/manage_place_summary.dart';
import '../../domain/usecases/delete_place.dart';
import '../../domain/usecases/update_place.dart';
import '../../domain/usecases/watch_manage_place_summary.dart';
import 'manage_place_event.dart';
import 'manage_place_state.dart';

class ManagePlaceBloc extends Bloc<ManagePlaceEvent, ManagePlaceState> {
  ManagePlaceBloc(this._watchSummary, this._updatePlace, this._deletePlace)
    : super(const ManagePlaceState()) {
    on<ManagePlaceStarted>(_onStarted);
    on<ManagePlaceRenamed>(_onRenamed);
    on<ManagePlaceDeleted>(_onDeleted);
    on<ManagePlaceFeedbackCleared>(_onFeedbackCleared);
  }

  final WatchManagePlaceSummary _watchSummary;
  final UpdatePlace _updatePlace;
  final DeletePlace _deletePlace;

  Future<void> _onStarted(
    ManagePlaceStarted event,
    Emitter<ManagePlaceState> emit,
  ) => emit.forEach<ManagePlaceSummary?>(
    _watchSummary(event.placeId),
    onData: (summary) => state.copyWith(
      loading: false,
      summary: summary,
      clearSummary: summary == null,
    ),
  );

  Future<void> _onRenamed(
    ManagePlaceRenamed event,
    Emitter<ManagePlaceState> emit,
  ) async {
    final res = await _updatePlace(id: event.placeId, name: event.name);
    if (res is Err<void>) {
      emit(state.copyWith(error: failureText(res.failure)));
    }
  }

  Future<void> _onDeleted(
    ManagePlaceDeleted event,
    Emitter<ManagePlaceState> emit,
  ) async {
    final res = await _deletePlace(event.placeId);
    switch (res) {
      case Ok<void>():
        emit(state.copyWith(deleted: true));
      case Err<void>(:final failure):
        emit(state.copyWith(error: failureText(failure)));
    }
  }

  void _onFeedbackCleared(
    ManagePlaceFeedbackCleared event,
    Emitter<ManagePlaceState> emit,
  ) => emit(state.copyWith(clearError: true));
}

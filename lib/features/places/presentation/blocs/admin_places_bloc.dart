import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/result/result.dart';
import '../../../../core/util/run_action.dart';
import '../../domain/entities/place_admin_item.dart';
import '../../domain/usecases/delete_place.dart';
import '../../domain/usecases/update_place.dart';
import '../../domain/usecases/watch_place_admin_items.dart';
import 'admin_places_event.dart';
import 'admin_places_state.dart';

class AdminPlacesBloc extends Bloc<AdminPlacesEvent, AdminPlacesState> {
  AdminPlacesBloc(this._watchItems, this._updatePlace, this._deletePlace)
    : super(const AdminPlacesState()) {
    on<AdminPlacesStarted>(_onStarted);
    on<AdminPlaceRenamed>(_onRenamed);
    on<AdminPlaceDeleted>(_onDeleted);
    on<AdminPlacesFeedbackCleared>(_onFeedbackCleared);
  }

  final WatchPlaceAdminItems _watchItems;
  final UpdatePlace _updatePlace;
  final DeletePlace _deletePlace;

  Future<void> _onStarted(
    AdminPlacesStarted event,
    Emitter<AdminPlacesState> emit,
  ) => emit.forEach<List<PlaceAdminItem>>(
    _watchItems(),
    onData: (items) => state.copyWith(loading: false, items: items),
  );

  Future<void> _onRenamed(
    AdminPlaceRenamed event,
    Emitter<AdminPlacesState> emit,
  ) async {
    final res = await _updatePlace(id: event.id, name: event.name);
    if (res is Err<void>) {
      emit(state.copyWith(error: failureText(res.failure)));
    }
  }

  Future<void> _onDeleted(
    AdminPlaceDeleted event,
    Emitter<AdminPlacesState> emit,
  ) async {
    final res = await _deletePlace(event.id);
    if (res is Err<void>) {
      emit(state.copyWith(error: failureText(res.failure)));
    }
  }

  void _onFeedbackCleared(
    AdminPlacesFeedbackCleared event,
    Emitter<AdminPlacesState> emit,
  ) => emit(state.copyWith(clearError: true));
}

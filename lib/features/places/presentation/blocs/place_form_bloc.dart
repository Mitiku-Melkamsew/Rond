import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/result/result.dart';
import '../../../../core/util/run_action.dart';
import '../../domain/usecases/create_place.dart';
import 'place_form_event.dart';
import 'place_form_state.dart';

class PlaceFormBloc extends Bloc<PlaceFormEvent, PlaceFormState> {
  PlaceFormBloc(this._createPlace) : super(const PlaceFormState()) {
    on<PlaceFormSubmitted>(_onSubmitted);
  }

  final CreatePlace _createPlace;

  Future<void> _onSubmitted(
    PlaceFormSubmitted event,
    Emitter<PlaceFormState> emit,
  ) async {
    if (state.busy) return;
    emit(const PlaceFormState(busy: true));
    final res = await _createPlace(
      name: event.name,
      firstSlotStart: event.firstSlotStart,
      firstSlotDayOffset: event.firstSlotDayOffset,
      firstSlotMinutes: event.firstSlotMinutes,
    );
    switch (res) {
      case Ok<String>(:final value):
        emit(PlaceFormState(createdPlaceId: value));
      case Err<String>(:final failure):
        emit(PlaceFormState(error: failureText(failure)));
    }
  }
}

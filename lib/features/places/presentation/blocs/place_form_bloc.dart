import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/clock/clock.dart';
import '../../../../core/result/result.dart';
import '../../../../core/util/run_action.dart';
import '../../../schedule/domain/entities/night_view.dart';
import '../../domain/usecases/create_place.dart';
import 'place_form_event.dart';
import 'place_form_state.dart';

class PlaceFormBloc extends Bloc<PlaceFormEvent, PlaceFormState> {
  PlaceFormBloc(this._createPlace, this._nights, this._clock)
    : super(const PlaceFormState()) {
    on<PlaceFormSubmitted>(_onSubmitted);
  }

  final CreatePlace _createPlace;
  final NightViewBuilder _nights;
  final Clock _clock;

  Future<void> _onSubmitted(
    PlaceFormSubmitted event,
    Emitter<PlaceFormState> emit,
  ) async {
    if (state.busy) return;
    emit(const PlaceFormState(busy: true));
    final today = _nights.nightOf(_clock.now());
    final res = await _createPlace(
      name: event.name,
      guardsPerSlot: 1,
      firstSlotStart: event.firstSlotStart,
      firstSlotDayOffset: event.firstSlotDayOffset,
      firstSlotMinutes: event.firstSlotMinutes,
      anchorDate: today,
    );
    switch (res) {
      case Ok<String>(:final value):
        emit(PlaceFormState(createdPlaceId: value));
      case Err<String>(:final failure):
        emit(PlaceFormState(error: failureText(failure)));
    }
  }
}

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/schedule_data.dart';
import '../../domain/usecases/watch_guard_picker.dart';
import 'add_guard_event.dart';
import 'add_guard_state.dart';

class AddGuardBloc extends Bloc<AddGuardEvent, AddGuardState> {
  AddGuardBloc(this._watchGuardPicker) : super(const AddGuardState()) {
    on<AddGuardStarted>(_onStarted);
    on<AddGuardSourceChanged>(_onSourceChanged);
    on<AddGuardQueryChanged>(_onQueryChanged);
  }

  final WatchGuardPicker _watchGuardPicker;

  Future<void> _onStarted(AddGuardStarted event, Emitter<AddGuardState> emit) =>
      emit.forEach<GuardPickerData>(
        _watchGuardPicker(event.placeId),
        onData: (data) => state.copyWith(loading: false, data: data),
      );

  void _onSourceChanged(
    AddGuardSourceChanged event,
    Emitter<AddGuardState> emit,
  ) => emit(state.copyWith(showOthers: event.others));

  void _onQueryChanged(
    AddGuardQueryChanged event,
    Emitter<AddGuardState> emit,
  ) => emit(state.copyWith(query: event.query));
}

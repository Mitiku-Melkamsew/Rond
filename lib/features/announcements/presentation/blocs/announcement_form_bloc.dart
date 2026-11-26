import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/result/result.dart';
import '../../../../core/util/run_action.dart';
import '../../../places/domain/entities/place.dart';
import '../../../places/domain/usecases/watch_place.dart';
import '../../domain/usecases/post_announcement.dart';
import '../../domain/usecases/update_announcement.dart';
import 'announcement_form_event.dart';
import 'announcement_form_state.dart';

class AnnouncementFormBloc
    extends Bloc<AnnouncementFormEvent, AnnouncementFormState> {
  AnnouncementFormBloc(
    this._watchPlace,
    this._postAnnouncement,
    this._updateAnnouncement,
  ) : super(const AnnouncementFormState()) {
    on<AnnouncementFormStarted>(_onStarted);
    on<AnnouncementTargetChanged>(_onTargetChanged);
    on<AnnouncementSubmitted>(_onSubmitted);
  }

  final WatchPlace _watchPlace;
  final PostAnnouncement _postAnnouncement;
  final UpdateAnnouncement _updateAnnouncement;

  Future<void> _onStarted(
    AnnouncementFormStarted event,
    Emitter<AnnouncementFormState> emit,
  ) async {
    final target = event.existing?.placeId ?? event.placeId;
    emit(
      AnnouncementFormState(
        loading: target != null,
        placeId: target,
        existing: event.existing,
        allPlaces: target == null,
      ),
    );
    if (target == null) return;
    await emit.forEach<Place?>(
      _watchPlace(target),
      onData: (place) => state.copyWith(
        loading: false,
        placeName: place?.displayName ?? place?.name,
      ),
    );
  }

  void _onTargetChanged(
    AnnouncementTargetChanged event,
    Emitter<AnnouncementFormState> emit,
  ) => emit(state.copyWith(allPlaces: event.allPlaces));

  Future<void> _onSubmitted(
    AnnouncementSubmitted event,
    Emitter<AnnouncementFormState> emit,
  ) async {
    if (state.busy) return;
    emit(state.copyWith(busy: true, clearError: true, done: false));
    final e = state.existing;
    final res = e != null
        ? await _updateAnnouncement(
            id: e.id,
            title: event.title,
            body: event.body,
          )
        : await _postAnnouncement(
            placeId: state.allPlaces ? null : state.placeId,
            title: event.title,
            body: event.body,
          );
    switch (res) {
      case Ok<void>():
        emit(state.copyWith(busy: false, done: true));
      case Err<void>(:final failure):
        emit(state.copyWith(busy: false, error: failureText(failure)));
    }
  }
}

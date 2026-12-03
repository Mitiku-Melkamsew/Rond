import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/result/result.dart';
import '../../../../core/util/run_action.dart';
import '../../../places/domain/entities/place.dart';
import '../../../places/domain/usecases/watch_place.dart';
import '../../domain/usecases/post_announcement.dart';
import '../../domain/usecases/update_announcement.dart';
import '../../domain/usecases/watch_postable_places.dart';
import 'announcement_form_event.dart';
import 'announcement_form_state.dart';

class AnnouncementFormBloc
    extends Bloc<AnnouncementFormEvent, AnnouncementFormState> {
  AnnouncementFormBloc(
    this._watchPlace,
    this._postAnnouncement,
    this._updateAnnouncement, {
    WatchPostablePlaces? watchPostablePlaces,
  }) : _watchPostablePlaces = watchPostablePlaces,
       super(const AnnouncementFormState()) {
    on<AnnouncementFormStarted>(_onStarted);
    on<AnnouncementTargetChanged>(_onTargetChanged);
    on<AnnouncementDestinationChanged>(_onDestinationChanged);
    on<AnnouncementSubmitted>(_onSubmitted);
  }

  final WatchPlace _watchPlace;
  final PostAnnouncement _postAnnouncement;
  final UpdateAnnouncement _updateAnnouncement;
  final WatchPostablePlaces? _watchPostablePlaces;

  Future<void> _onStarted(
    AnnouncementFormStarted event,
    Emitter<AnnouncementFormState> emit,
  ) async {
    final target = event.existing?.placeId ?? event.placeId;
    final needsPlaceList = target == null && event.existing == null;
    emit(
      AnnouncementFormState(
        loading: target != null || (needsPlaceList && !event.canPostAll),
        placeId: target,
        existing: event.existing,
        allPlaces: target == null && event.canPostAll,
      ),
    );
    if (target != null) {
      await emit.forEach<Place?>(
        _watchPlace(target),
        onData: (place) => state.copyWith(
          loading: false,
          placeName: place?.displayName ?? place?.name,
        ),
      );
      return;
    }
    final watchPlaces = _watchPostablePlaces;
    if (!needsPlaceList || watchPlaces == null) {
      emit(state.copyWith(loading: false));
      return;
    }
    await emit.forEach<List<Place>>(
      watchPlaces(),
      onData: (places) {
        final first = places.firstOrNull;
        if (event.canPostAll) {
          return state.copyWith(loading: false, places: places);
        }
        return state.copyWith(
          loading: false,
          places: places,
          placeId: first?.id,
          placeName: first?.displayName,
          allPlaces: false,
          clearPlaceName: first == null,
        );
      },
    );
  }

  void _onTargetChanged(
    AnnouncementTargetChanged event,
    Emitter<AnnouncementFormState> emit,
  ) => emit(state.copyWith(allPlaces: event.allPlaces));

  void _onDestinationChanged(
    AnnouncementDestinationChanged event,
    Emitter<AnnouncementFormState> emit,
  ) {
    final place = event.placeId == null
        ? null
        : state.places.where((p) => p.id == event.placeId).firstOrNull;
    emit(
      state.copyWith(
        allPlaces: event.placeId == null,
        placeId: event.placeId,
        placeName: place?.displayName,
        clearPlaceId: event.placeId == null,
        clearPlaceName: place == null,
      ),
    );
  }

  Future<void> _onSubmitted(
    AnnouncementSubmitted event,
    Emitter<AnnouncementFormState> emit,
  ) async {
    if (state.busy) return;
    if (!state.allPlaces && state.placeId == null) {
      emit(state.copyWith(error: 'Choose a place to post to.'));
      return;
    }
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

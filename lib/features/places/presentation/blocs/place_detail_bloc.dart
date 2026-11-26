import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/place_detail_data.dart';
import '../../domain/usecases/watch_place_detail.dart';
import 'place_detail_event.dart';
import 'place_detail_state.dart';

class PlaceDetailBloc extends Bloc<PlaceDetailEvent, PlaceDetailState> {
  PlaceDetailBloc(this._watchPlaceDetail) : super(const PlaceDetailState()) {
    on<PlaceDetailStarted>(_onStarted);
  }

  final WatchPlaceDetail _watchPlaceDetail;

  Future<void> _onStarted(
    PlaceDetailStarted event,
    Emitter<PlaceDetailState> emit,
  ) => emit.forEach<PlaceDetailData>(
    _watchPlaceDetail(event.placeId),
    onData: (data) => PlaceDetailState(loading: false, data: data),
  );
}

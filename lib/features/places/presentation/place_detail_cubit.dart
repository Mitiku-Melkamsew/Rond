import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/watch_place_duties.dart';

class PlaceDetailState {
  const PlaceDetailState({this.loading = true, this.data});
  final bool loading;
  final PlaceDetailData? data;
}

class PlaceDetailCubit extends Cubit<PlaceDetailState> {
  PlaceDetailCubit(WatchPlaceDetail watch, String placeId)
    : super(const PlaceDetailState()) {
    _sub = watch(
      placeId,
    ).listen((d) => emit(PlaceDetailState(loading: false, data: d)));
  }
  late final StreamSubscription<PlaceDetailData> _sub;

  @override
  Future<void> close() async {
    await _sub.cancel();
    return super.close();
  }
}

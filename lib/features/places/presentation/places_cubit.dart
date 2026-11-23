import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/place_duty.dart';
import '../domain/watch_place_duties.dart';

sealed class PlacesState extends Equatable {
  const PlacesState();
  @override
  List<Object?> get props => [];
}

class PlacesLoading extends PlacesState {
  const PlacesLoading();
}

class PlacesLoaded extends PlacesState {
  const PlacesLoaded(this.places);
  final List<PlaceDuty> places;
  @override
  List<Object?> get props => [places];
}

class PlacesError extends PlacesState {
  const PlacesError(this.message);
  final String message;
  @override
  List<Object?> get props => [message];
}

class PlacesCubit extends Cubit<PlacesState> {
  PlacesCubit(WatchPlaceDuties watch) : super(const PlacesLoading()) {
    _sub = watch().listen(
      (d) => emit(PlacesLoaded(d)),
      onError: (Object e) => emit(PlacesError(e.toString())),
    );
  }
  late final StreamSubscription<List<PlaceDuty>> _sub;

  @override
  Future<void> close() async {
    await _sub.cancel();
    return super.close();
  }
}

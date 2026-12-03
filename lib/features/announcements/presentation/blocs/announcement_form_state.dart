import 'package:equatable/equatable.dart';

import '../../../places/domain/entities/place.dart';
import '../../domain/entities/announcement.dart';

class AnnouncementFormState extends Equatable {
  const AnnouncementFormState({
    this.loading = false,
    this.placeId,
    this.placeName,
    this.places = const [],
    this.existing,
    this.allPlaces = false,
    this.busy = false,
    this.error,
    this.done = false,
  });

  final bool loading;
  final String? placeId;
  final String? placeName;

  /// Places this user may post to (ANN-1, ANN-2).
  final List<Place> places;
  final Announcement? existing;
  final bool allPlaces;
  final bool busy;
  final String? error;
  final bool done;

  bool get editing => existing != null;

  AnnouncementFormState copyWith({
    bool? loading,
    String? placeId,
    String? placeName,
    List<Place>? places,
    Announcement? existing,
    bool? allPlaces,
    bool? busy,
    String? error,
    bool clearError = false,
    bool clearPlaceId = false,
    bool clearPlaceName = false,
    bool? done,
  }) => AnnouncementFormState(
    loading: loading ?? this.loading,
    placeId: clearPlaceId ? null : (placeId ?? this.placeId),
    placeName: clearPlaceName ? null : (placeName ?? this.placeName),
    places: places ?? this.places,
    existing: existing ?? this.existing,
    allPlaces: allPlaces ?? this.allPlaces,
    busy: busy ?? this.busy,
    error: clearError ? null : (error ?? this.error),
    done: done ?? this.done,
  );

  @override
  List<Object?> get props => [
    loading,
    placeId,
    placeName,
    places,
    existing,
    allPlaces,
    busy,
    error,
    done,
  ];
}

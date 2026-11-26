import 'package:equatable/equatable.dart';

import '../../domain/entities/announcement.dart';

class AnnouncementFormState extends Equatable {
  const AnnouncementFormState({
    this.loading = false,
    this.placeId,
    this.placeName,
    this.existing,
    this.allPlaces = false,
    this.busy = false,
    this.error,
    this.done = false,
  });

  final bool loading;
  final String? placeId;
  final String? placeName;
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
    Announcement? existing,
    bool? allPlaces,
    bool? busy,
    String? error,
    bool clearError = false,
    bool? done,
  }) => AnnouncementFormState(
    loading: loading ?? this.loading,
    placeId: placeId ?? this.placeId,
    placeName: placeName ?? this.placeName,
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
    existing,
    allPlaces,
    busy,
    error,
    done,
  ];
}

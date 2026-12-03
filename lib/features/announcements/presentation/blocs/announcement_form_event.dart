import 'package:equatable/equatable.dart';

import '../../domain/entities/announcement.dart';

sealed class AnnouncementFormEvent extends Equatable {
  const AnnouncementFormEvent();
  @override
  List<Object?> get props => [];
}

class AnnouncementFormStarted extends AnnouncementFormEvent {
  const AnnouncementFormStarted({
    this.placeId,
    this.existing,
    this.canPostAll = true,
  });
  final String? placeId;
  final Announcement? existing;

  /// General admins may post to all places (ANN-1); coordinators may not.
  final bool canPostAll;
  @override
  List<Object?> get props => [placeId, existing, canPostAll];
}

/// [placeId] null means all places.
class AnnouncementDestinationChanged extends AnnouncementFormEvent {
  const AnnouncementDestinationChanged(this.placeId);
  final String? placeId;
  @override
  List<Object?> get props => [placeId];
}

/// Kept for the two-option segmented control on place-scoped compose.
class AnnouncementTargetChanged extends AnnouncementFormEvent {
  const AnnouncementTargetChanged(this.allPlaces);
  final bool allPlaces;
  @override
  List<Object?> get props => [allPlaces];
}

class AnnouncementSubmitted extends AnnouncementFormEvent {
  const AnnouncementSubmitted({required this.title, required this.body});
  final String title;
  final String body;
  @override
  List<Object?> get props => [title, body];
}

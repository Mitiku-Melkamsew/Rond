import 'package:equatable/equatable.dart';

import '../../domain/entities/announcement.dart';

sealed class AnnouncementFormEvent extends Equatable {
  const AnnouncementFormEvent();
  @override
  List<Object?> get props => [];
}

class AnnouncementFormStarted extends AnnouncementFormEvent {
  const AnnouncementFormStarted({this.placeId, this.existing});
  final String? placeId;
  final Announcement? existing;
  @override
  List<Object?> get props => [placeId, existing];
}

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

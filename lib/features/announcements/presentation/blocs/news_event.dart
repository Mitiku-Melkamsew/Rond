import 'package:equatable/equatable.dart';

sealed class NewsEvent extends Equatable {
  const NewsEvent();
  @override
  List<Object?> get props => [];
}

class NewsStarted extends NewsEvent {
  const NewsStarted();
}

class NewsDeleteRequested extends NewsEvent {
  const NewsDeleteRequested(this.announcementId);
  final String announcementId;
  @override
  List<Object?> get props => [announcementId];
}

class NewsFeedbackCleared extends NewsEvent {
  const NewsFeedbackCleared();
}

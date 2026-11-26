import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/result/result.dart';
import '../../../../core/util/run_action.dart';
import '../../domain/entities/feed_item.dart';
import '../../domain/usecases/delete_announcement.dart';
import '../../domain/usecases/watch_announcement_feed.dart';
import 'news_event.dart';
import 'news_state.dart';

class NewsBloc extends Bloc<NewsEvent, NewsState> {
  NewsBloc(this._watchFeed, this._deleteAnnouncement)
    : super(const NewsState()) {
    on<NewsStarted>(_onStarted);
    on<NewsDeleteRequested>(_onDeleteRequested);
    on<NewsFeedbackCleared>(_onFeedbackCleared);
  }

  final WatchAnnouncementFeed _watchFeed;
  final DeleteAnnouncement _deleteAnnouncement;

  Future<void> _onStarted(NewsStarted event, Emitter<NewsState> emit) =>
      emit.forEach<List<FeedItem>>(
        _watchFeed(),
        onData: (items) => state.copyWith(loading: false, items: items),
      );

  Future<void> _onDeleteRequested(
    NewsDeleteRequested event,
    Emitter<NewsState> emit,
  ) async {
    final res = await _deleteAnnouncement(event.announcementId);
    if (res is Err<void>) {
      emit(state.copyWith(error: failureText(res.failure)));
    }
  }

  void _onFeedbackCleared(NewsFeedbackCleared event, Emitter<NewsState> emit) =>
      emit(state.copyWith(clearError: true));
}

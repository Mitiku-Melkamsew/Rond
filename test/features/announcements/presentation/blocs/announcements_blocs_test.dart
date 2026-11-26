import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rond/core/result/failure.dart';
import 'package:rond/core/result/result.dart';
import 'package:rond/features/announcements/domain/entities/announcement.dart';
import 'package:rond/features/announcements/domain/entities/feed_item.dart';
import 'package:rond/features/announcements/domain/usecases/delete_announcement.dart';
import 'package:rond/features/announcements/domain/usecases/post_announcement.dart';
import 'package:rond/features/announcements/domain/usecases/update_announcement.dart';
import 'package:rond/features/announcements/domain/usecases/watch_announcement_feed.dart';
import 'package:rond/features/announcements/presentation/blocs/announcement_form_bloc.dart';
import 'package:rond/features/announcements/presentation/blocs/announcement_form_event.dart';
import 'package:rond/features/announcements/presentation/blocs/announcement_form_state.dart';
import 'package:rond/features/announcements/presentation/blocs/news_bloc.dart';
import 'package:rond/features/announcements/presentation/blocs/news_event.dart';
import 'package:rond/features/announcements/presentation/blocs/news_state.dart';
import 'package:rond/features/places/domain/entities/place.dart';
import 'package:rond/features/places/domain/usecases/watch_place.dart';

class _MockWatchFeed extends Mock implements WatchAnnouncementFeed {}

class _MockDeleteAnn extends Mock implements DeleteAnnouncement {}

class _MockWatchPlace extends Mock implements WatchPlace {}

class _MockPostAnn extends Mock implements PostAnnouncement {}

class _MockUpdateAnn extends Mock implements UpdateAnnouncement {}

void main() {
  final feed = [
    FeedItem(
      Announcement(
        id: 'a1',
        title: 'Hi',
        body: 'All',
        createdAt: DateTime.utc(2026, 11, 25),
      ),
      null,
      true,
    ),
  ];

  blocTest<NewsBloc, NewsState>(
    'NewsBloc streams feed and handles delete errors cleanly',
    build: () {
      final watch = _MockWatchFeed();
      final del = _MockDeleteAnn();
      when(() => watch()).thenAnswer((_) => Stream.value(feed));
      when(
        () => del('a1'),
      ).thenAnswer((_) async => const Err<void>(OfflineFailure()));
      return NewsBloc(watch, del);
    },
    act: (b) async {
      b.add(const NewsStarted());
      await Future<void>.delayed(Duration.zero);
      b.add(const NewsDeleteRequested('a1'));
      await Future<void>.delayed(Duration.zero);
      b.add(const NewsFeedbackCleared());
    },
    expect: () => [
      NewsState(loading: false, items: feed),
      NewsState(loading: false, items: feed, error: 'Connect to edit'),
      NewsState(loading: false, items: feed),
    ],
  );

  blocTest<AnnouncementFormBloc, AnnouncementFormState>(
    'AnnouncementFormBloc supports create for place/all and edit mode',
    build: () {
      final watchPlace = _MockWatchPlace();
      final post = _MockPostAnn();
      final update = _MockUpdateAnn();
      when(() => watchPlace('p1')).thenAnswer(
        (_) => Stream.value(
          Place(
            id: 'p1',
            name: 'north gate',
            guardsPerSlot: 1,
            rotationAnchorDate: DateTime.utc(2026, 11, 1),
          ),
        ),
      );
      when(
        () => post(placeId: null, title: 'T', body: 'B'),
      ).thenAnswer((_) async => const Ok<void>(null));
      when(
        () => update(id: 'a1', title: 'T2', body: 'B2'),
      ).thenAnswer((_) async => const Err<void>(ValidationFailure('Invalid')));
      return AnnouncementFormBloc(watchPlace, post, update);
    },
    act: (b) async {
      b.add(const AnnouncementFormStarted(placeId: 'p1'));
      await Future<void>.delayed(Duration.zero);
      b.add(const AnnouncementTargetChanged(true));
      b.add(const AnnouncementSubmitted(title: 'T', body: 'B'));
      await Future<void>.delayed(Duration.zero);
      b.add(
        AnnouncementFormStarted(
          existing: Announcement(
            id: 'a1',
            placeId: null,
            title: 'Old',
            body: 'Old',
            createdAt: DateTime.utc(2026, 11, 25),
          ),
        ),
      );
      await Future<void>.delayed(Duration.zero);
      b.add(const AnnouncementSubmitted(title: 'T2', body: 'B2'));
    },
    expect: () => [
      const AnnouncementFormState(loading: true, placeId: 'p1'),
      const AnnouncementFormState(
        loading: false,
        placeId: 'p1',
        placeName: 'North Gate',
      ),
      const AnnouncementFormState(
        loading: false,
        placeId: 'p1',
        placeName: 'North Gate',
        allPlaces: true,
      ),
      const AnnouncementFormState(
        loading: false,
        placeId: 'p1',
        placeName: 'North Gate',
        allPlaces: true,
        busy: true,
      ),
      const AnnouncementFormState(
        loading: false,
        placeId: 'p1',
        placeName: 'North Gate',
        allPlaces: true,
        done: true,
      ),
      AnnouncementFormState(
        loading: false,
        existing: Announcement(
          id: 'a1',
          placeId: null,
          title: 'Old',
          body: 'Old',
          createdAt: DateTime.utc(2026, 11, 25),
        ),
        allPlaces: true,
      ),
      AnnouncementFormState(
        loading: false,
        existing: Announcement(
          id: 'a1',
          placeId: null,
          title: 'Old',
          body: 'Old',
          createdAt: DateTime.utc(2026, 11, 25),
        ),
        allPlaces: true,
        busy: true,
      ),
      AnnouncementFormState(
        loading: false,
        existing: Announcement(
          id: 'a1',
          placeId: null,
          title: 'Old',
          body: 'Old',
          createdAt: DateTime.utc(2026, 11, 25),
        ),
        allPlaces: true,
        error: 'Invalid',
      ),
    ],
  );
}

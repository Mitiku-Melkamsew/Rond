import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rond/core/result/failure.dart';
import 'package:rond/core/result/result.dart';
import 'package:rond/features/announcements/domain/entities/announcement.dart';
import 'package:rond/features/announcements/domain/repositories/announcements_repository.dart';
import 'package:rond/features/announcements/domain/usecases/delete_announcement.dart';
import 'package:rond/features/announcements/domain/usecases/post_announcement.dart';
import 'package:rond/features/announcements/domain/usecases/update_announcement.dart';
import 'package:rond/features/announcements/domain/usecases/watch_announcement_feed.dart';
import 'package:rond/features/announcements/domain/usecases/watch_announcements.dart';
import 'package:rond/features/auth/domain/entities/current_user.dart';
import 'package:rond/features/auth/domain/entities/permissions.dart';
import 'package:rond/features/auth/domain/repositories/auth_repository.dart';
import 'package:rond/features/members/domain/entities/membership.dart';
import 'package:rond/features/members/domain/repositories/members_repository.dart';
import 'package:rond/features/places/domain/entities/place.dart';
import 'package:rond/features/places/domain/repositories/places_repository.dart';
import 'package:rond/features/sync/domain/usecases/sync_snapshot.dart';

class _MockAnnouncements extends Mock implements AnnouncementsRepository {}

class _MockPlaces extends Mock implements PlacesRepository {}

class _MockAuth extends Mock implements AuthRepository {}

class _MockSync extends Mock implements SyncSnapshot {}

class _MockMembers extends Mock implements MembersRepository {}

void main() {
  late _MockAnnouncements repo;
  late _MockPlaces places;
  late _MockAuth auth;
  late _MockSync sync;

  setUp(() {
    repo = _MockAnnouncements();
    places = _MockPlaces();
    auth = _MockAuth();
    sync = _MockSync();
    when(() => sync()).thenAnswer((_) async => Ok(DateTime.utc(2026, 11, 25)));
  });

  test(
    'ANN-1..3 validates title/body limits, posts announcement, and computes feed manage rights',
    () async {
      const coord = CurrentUser(
        id: 'c1',
        name: 'Coord',
        phone: '1',
        isGeneralAdmin: false,
        coordinatorPlaceIds: {'p1'},
      );
      when(
        () => auth.watchCurrentUser(),
      ).thenAnswer((_) => Stream.value(coord));

      final post = PostAnnouncement(repo, auth, sync);
      expect(
        (await post(title: ' ', body: 'hi') as Err<void>).failure,
        isA<ValidationFailure>(),
      );
      expect(
        (await post(title: 'a' * 101, body: 'hi') as Err<void>).failure,
        isA<ValidationFailure>(),
      );
      expect(
        (await post(title: 'Ok', body: '   ') as Err<void>).failure,
        isA<ValidationFailure>(),
      );
      expect(
        (await post(title: 'Ok', body: 'x' * 2001) as Err<void>).failure,
        isA<ValidationFailure>(),
      );

      when(
        () => repo.create(
          placeId: 'p1',
          title: 'Gate',
          body: 'Torch needed',
          createdBy: 'c1',
        ),
      ).thenAnswer((_) async => const Ok<void>(null));
      expect(
        await post(placeId: 'p1', title: ' Gate ', body: ' Torch needed '),
        isA<Ok<void>>(),
      );

      when(() => repo.watchAnnouncements()).thenAnswer(
        (_) => Stream.value([
          Announcement(
            id: 'a1',
            title: 'All',
            body: 'b1',
            createdAt: DateTime.utc(2026, 11, 25, 2),
          ),
          Announcement(
            id: 'a2',
            placeId: 'p1',
            title: 'Mine',
            body: 'b2',
            createdAt: DateTime.utc(2026, 11, 25, 1),
          ),
        ]),
      );
      when(
        () => places.watchPlaces(),
      ).thenAnswer((_) => Stream.value([Place(id: 'p1', name: 'North Gate')]));

      final members = _MockMembers();
      when(
        () => members.watchMemberships(),
      ).thenAnswer((_) => Stream.value(const <Membership>[]));
      final feed = await WatchAnnouncementFeed(
        repo,
        places,
        auth,
        const Permissions(),
        members,
      )().first;
      expect(feed[0].placeName, isNull);
      expect(feed[0].canManage, isFalse);
      expect(feed[1].placeName, 'North Gate');
      expect(feed[1].canManage, isTrue);
      expect(feed[1].props, [feed[1].announcement, 'North Gate', true, true]);
      expect(feed[0].isMine, isFalse);
      expect(feed[1].announcement.props, isNotEmpty);

      when(
        () => repo.watchAnnouncements(),
      ).thenAnswer((_) => Stream.value(const []));
      expect(await WatchAnnouncements(repo)().first, isEmpty);

      final upd = UpdateAnnouncement(repo, sync);
      expect(
        (await upd(id: 'a2', title: '', body: 'b') as Err<void>).failure,
        isA<ValidationFailure>(),
      );
      when(
        () => repo.update(id: 'a2', title: 'New', body: 'Body'),
      ).thenAnswer((_) async => const Ok<void>(null));
      expect(
        await upd(id: 'a2', title: ' New ', body: ' Body '),
        isA<Ok<void>>(),
      );

      when(
        () => repo.delete('a2'),
      ).thenAnswer((_) async => const Ok<void>(null));
      expect(await DeleteAnnouncement(repo, sync)('a2'), isA<Ok<void>>());

      when(() => auth.watchCurrentUser()).thenAnswer((_) => Stream.value(null));
      expect(
        (await post(title: 'Hi', body: 'There') as Err<void>).failure,
        isA<UnauthorizedFailure>(),
      );
    },
  );
}

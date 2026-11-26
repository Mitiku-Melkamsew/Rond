import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rond/core/result/failure.dart';
import 'package:rond/core/result/result.dart';
import 'package:rond/core/time/community_time.dart';
import 'package:rond/features/places/domain/entities/guard_home_data.dart';
import 'package:rond/features/places/domain/entities/place.dart';
import 'package:rond/features/places/domain/entities/place_admin_item.dart';
import 'package:rond/features/places/domain/usecases/create_place.dart';
import 'package:rond/features/places/domain/usecases/delete_place.dart';
import 'package:rond/features/places/domain/usecases/update_place.dart';
import 'package:rond/features/places/domain/usecases/watch_place_admin_items.dart';
import 'package:rond/features/places/domain/usecases/watch_place_detail.dart';
import 'package:rond/features/places/domain/usecases/watch_place_duties.dart';
import 'package:rond/features/places/domain/usecases/watch_guard_home.dart';
import 'package:rond/features/places/domain/usecases/watch_manage_place_summary.dart';
import 'package:rond/features/places/presentation/blocs/admin_places_bloc.dart';
import 'package:rond/features/places/presentation/blocs/admin_places_event.dart';
import 'package:rond/features/places/presentation/blocs/admin_places_state.dart';
import 'package:rond/features/places/presentation/blocs/manage_place_bloc.dart';
import 'package:rond/features/places/presentation/blocs/manage_place_event.dart';
import 'package:rond/features/places/presentation/blocs/manage_place_state.dart';
import 'package:rond/features/places/presentation/blocs/place_detail_event.dart';
import 'package:rond/features/places/presentation/blocs/place_form_bloc.dart';
import 'package:rond/features/places/presentation/blocs/place_form_event.dart';
import 'package:rond/features/places/presentation/blocs/places_event.dart';
import 'package:rond/features/schedule/domain/entities/night_view.dart';
import 'package:rond/features/schedule/domain/entities/shift.dart';
import 'package:rond/features/schedule/domain/entities/time_range.dart';
import 'package:timezone/data/latest.dart' as tzdata;

import '../../../../helpers/fake_clock.dart';

class _MockWatchAdminItems extends Mock implements WatchPlaceAdminItems {}

class _MockWatchSummary extends Mock implements WatchManagePlaceSummary {}

class _MockUpdatePlace extends Mock implements UpdatePlace {}

class _MockDeletePlace extends Mock implements DeletePlace {}

class _MockCreatePlace extends Mock implements CreatePlace {}

class _MockWatchDuties extends Mock implements WatchPlaceDuties {}

class _MockWatchHome extends Mock implements WatchGuardHome {}

class _MockWatchDetail extends Mock implements WatchPlaceDetail {}

void main() {
  setUpAll(() {
    tzdata.initializeTimeZones();
    registerFallbackValue(Duration.zero);
  });

  test('Place entities and bloc event/state props', () {
    final shift = Shift(
      id: 'sh1',
      placeId: 'p1',
      start: DateTime.utc(2026, 11, 26, 2),
      end: DateTime.utc(2026, 11, 26, 4),
      source: ShiftSource.generated,
      guardIds: const [],
    );
    final grp = OtherPlaceShiftGroup(
      placeId: 'p1',
      placeName: 'Market',
      shift: shift,
      guards: const [],
    );
    expect(grp.props, ['p1', 'Market', shift, const []]);
    expect(
      const GuardHomeData(
        todayShift: null,
        todayCompanions: [],
        otherPlacesSameShiftToday: [],
        upcomingShifts: [],
      ).props,
      [null, const [], const [], const []],
    );
    expect(const PlacesStarted().props, isEmpty);
    expect(const PlaceDetailStarted('p1').props, ['p1']);
    expect(const AdminPlacesStarted().props, isEmpty);
    expect(const AdminPlaceRenamed(id: 'p1', name: 'A').props, ['p1', 'A']);
    expect(const AdminPlaceDeleted('p1').props, ['p1']);
    expect(const AdminPlacesState().props, [true, const [], null]);
    expect(const ManagePlaceStarted('p1').props, ['p1']);
    expect(const ManagePlaceRenamed(placeId: 'p1', name: 'A').props, [
      'p1',
      'A',
    ]);
    expect(const ManagePlaceDeleted('p1').props, ['p1']);
    expect(const ManagePlaceState().props, [true, null, null, false]);
    expect(
      const PlaceFormSubmitted(
        name: 'Gate',
        firstSlotStart: Duration(hours: 18),
        firstSlotDayOffset: 0,
        firstSlotMinutes: 180,
      ).props,
      ['Gate', const Duration(hours: 18), 0, 180],
    );
    expect(_MockWatchDuties(), isNotNull);
    expect(_MockWatchHome(), isNotNull);
    expect(_MockWatchDetail(), isNotNull);
  });

  test(
    'AdminPlacesBloc covers rename, delete, error, and clear feedback',
    () async {
      final watch = _MockWatchAdminItems();
      final upd = _MockUpdatePlace();
      final del = _MockDeletePlace();
      final p1 = Place(
        id: 'p1',
        name: 'Market',
        guardsPerSlot: 1,
        rotationAnchorDate: DateTime.utc(2026, 11, 1),
      );

      when(
        () => watch(),
      ).thenAnswer((_) => Stream.value([PlaceAdminItem(p1, 1, const [])]));
      when(
        () => upd(id: 'p1', name: 'Bad'),
      ).thenAnswer((_) async => const Err<void>(ValidationFailure('invalid')));
      when(
        () => del('p1'),
      ).thenAnswer((_) async => const Err<void>(OfflineFailure()));

      final bloc = AdminPlacesBloc(watch, upd, del)
        ..add(const AdminPlacesStarted());
      await Future<void>.delayed(Duration.zero);

      bloc.add(const AdminPlaceRenamed(id: 'p1', name: 'Bad'));
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.error, 'invalid');

      bloc.add(const AdminPlacesFeedbackCleared());
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.error, isNull);

      bloc.add(const AdminPlaceDeleted('p1'));
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.error, isNotNull);
      await bloc.close();
    },
  );

  test(
    'ManagePlaceBloc & PlaceFormBloc cover error/deleted branches',
    () async {
      final watchSummary = _MockWatchSummary();
      final upd = _MockUpdatePlace();
      final del = _MockDeletePlace();
      final create = _MockCreatePlace();

      when(() => watchSummary('p1')).thenAnswer((_) => Stream.value(null));
      when(
        () => upd(id: 'p1', name: 'Bad'),
      ).thenAnswer((_) async => const Err<void>(ValidationFailure('bad name')));
      when(() => del('p1')).thenAnswer((_) async => const Ok<void>(null));

      final manageBloc = ManagePlaceBloc(watchSummary, upd, del)
        ..add(const ManagePlaceStarted('p1'));
      await Future<void>.delayed(Duration.zero);

      manageBloc.add(const ManagePlaceRenamed(placeId: 'p1', name: 'Bad'));
      await Future<void>.delayed(Duration.zero);
      expect(manageBloc.state.error, 'bad name');

      manageBloc.add(const ManagePlaceFeedbackCleared());
      await Future<void>.delayed(Duration.zero);
      expect(manageBloc.state.error, isNull);

      manageBloc.add(const ManagePlaceDeleted('p1'));
      await Future<void>.delayed(Duration.zero);
      expect(manageBloc.state.deleted, isTrue);

      when(
        () => del('p1'),
      ).thenAnswer((_) async => const Err<void>(OfflineFailure()));
      manageBloc.add(const ManagePlaceDeleted('p1'));
      await Future<void>.delayed(Duration.zero);
      expect(manageBloc.state.error, isNotNull);
      await manageBloc.close();

      when(
        () => create(
          name: any(named: 'name'),
          guardsPerSlot: any(named: 'guardsPerSlot'),
          firstSlotStart: any(named: 'firstSlotStart'),
          firstSlotDayOffset: any(named: 'firstSlotDayOffset'),
          firstSlotMinutes: any(named: 'firstSlotMinutes'),
          anchorDate: any(named: 'anchorDate'),
        ),
      ).thenAnswer((_) async => const Err<String>(OfflineFailure()));

      final time = TimezoneCommunityTime('Africa/Nairobi');
      final formBloc =
          PlaceFormBloc(
            create,
            NightViewBuilder(const CoverageChecker(), time),
            FakeClock(DateTime.utc(2026, 11, 26, 10)),
          )..add(
            const PlaceFormSubmitted(
              name: 'Gate',
              firstSlotStart: Duration(hours: 18),
              firstSlotDayOffset: 0,
              firstSlotMinutes: 180,
            ),
          );
      await Future<void>.delayed(Duration.zero);
      expect(formBloc.state.error, isNotNull);
      await formBloc.close();
    },
  );
}

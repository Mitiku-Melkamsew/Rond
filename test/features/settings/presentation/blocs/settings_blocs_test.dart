import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rond/core/result/failure.dart';
import 'package:rond/core/result/result.dart';
import 'package:rond/features/places/domain/entities/place.dart';
import 'package:rond/features/places/domain/entities/place_admin_item.dart';
import 'package:rond/features/places/domain/usecases/watch_place_admin_items.dart';
import 'package:rond/features/settings/domain/usecases/set_time_zone.dart';
import 'package:rond/features/settings/domain/usecases/watch_time_zone.dart';
import 'package:rond/features/settings/presentation/blocs/manage_dashboard_bloc.dart';
import 'package:rond/features/settings/presentation/blocs/manage_dashboard_event.dart';
import 'package:rond/features/settings/presentation/blocs/manage_dashboard_state.dart';
import 'package:rond/features/settings/presentation/blocs/time_zone_bloc.dart';
import 'package:rond/features/settings/presentation/blocs/time_zone_event.dart';
import 'package:rond/features/settings/presentation/blocs/time_zone_state.dart';

class _MockWatchTz extends Mock implements WatchTimeZone {}

class _MockSetTz extends Mock implements SetTimeZone {}

class _MockWatchAdminItems extends Mock implements WatchPlaceAdminItems {}

void main() {
  blocTest<TimeZoneBloc, TimeZoneState>(
    'TimeZoneBloc streams initial zone and submits success/failure',
    build: () {
      final watch = _MockWatchTz();
      final setTz = _MockSetTz();
      when(() => watch()).thenAnswer((_) => Stream.value('Africa/Nairobi'));
      when(
        () => setTz('Bad'),
      ).thenAnswer((_) async => const Err<void>(ValidationFailure('Bad tz')));
      when(
        () => setTz('Africa/Addis_Ababa'),
      ).thenAnswer((_) async => const Ok<void>(null));
      return TimeZoneBloc(watch, setTz);
    },
    act: (b) async {
      b.add(const TimeZoneStarted());
      await Future<void>.delayed(Duration.zero);
      b.add(const TimeZoneSubmitted('Bad'));
      await Future<void>.delayed(Duration.zero);
      b.add(const TimeZoneSubmitted('Africa/Addis_Ababa'));
    },
    expect: () => [
      const TimeZoneState(loading: false, zone: 'Africa/Nairobi'),
      const TimeZoneState(loading: false, zone: 'Africa/Nairobi', busy: true),
      const TimeZoneState(
        loading: false,
        zone: 'Africa/Nairobi',
        error: 'Bad tz',
      ),
      const TimeZoneState(loading: false, zone: 'Africa/Nairobi', busy: true),
      const TimeZoneState(loading: false, zone: 'Africa/Nairobi', done: true),
    ],
  );

  final items = [
    PlaceAdminItem(
      Place(
        id: 'p1',
        name: 'market',
        guardsPerSlot: 1,
        rotationAnchorDate: DateTime.utc(2026, 11, 1),
      ),
      2,
      const [],
    ),
  ];

  blocTest<ManageDashboardBloc, ManageDashboardState>(
    'ManageDashboardBloc streams managed places cleanly',
    build: () {
      final watch = _MockWatchAdminItems();
      when(() => watch()).thenAnswer((_) => Stream.value(items));
      return ManageDashboardBloc(watch);
    },
    act: (b) => b.add(const ManageDashboardStarted()),
    expect: () => [ManageDashboardState(loading: false, items: items)],
  );
}

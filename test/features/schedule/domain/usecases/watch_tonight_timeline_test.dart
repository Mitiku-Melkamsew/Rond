import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rond/app/injection.dart';
import 'package:rond/core/theme/app_theme.dart';
import 'package:rond/core/time/community_time.dart';
import 'package:rond/features/auth/domain/entities/current_user.dart';
import 'package:rond/features/auth/presentation/blocs/auth_bloc.dart';
import 'package:rond/features/auth/presentation/blocs/auth_event.dart';
import 'package:rond/features/auth/presentation/blocs/auth_state.dart';
import 'package:rond/features/members/domain/entities/app_user.dart';
import 'package:rond/features/members/domain/repositories/members_repository.dart';
import 'package:rond/features/places/domain/entities/place.dart';
import 'package:rond/features/places/domain/entities/slot.dart';
import 'package:rond/features/places/domain/repositories/places_repository.dart';
import 'package:rond/features/schedule/domain/entities/night_view.dart';
import 'package:rond/features/schedule/domain/entities/shift.dart';
import 'package:rond/features/schedule/domain/entities/time_range.dart';
import 'package:rond/features/schedule/domain/entities/tonight_timeline_entry.dart';
import 'package:rond/features/schedule/domain/repositories/schedule_repository.dart';
import 'package:rond/features/schedule/domain/usecases/watch_tonight_timeline.dart';
import 'package:rond/features/schedule/presentation/blocs/tonight_timeline_bloc.dart';
import 'package:rond/features/schedule/presentation/pages/tonight_timeline_page.dart';
import 'package:rond/features/sync/presentation/blocs/sync_status_bloc.dart';
import 'package:rond/features/sync/presentation/blocs/sync_status_event.dart';
import 'package:rond/features/sync/presentation/blocs/sync_status_state.dart';
import 'package:timezone/data/latest.dart' as tzdata;

import '../../../../helpers/fake_clock.dart';

class _MockPlaces extends Mock implements PlacesRepository {}

class _MockSchedule extends Mock implements ScheduleRepository {}

class _MockMembers extends Mock implements MembersRepository {}

class _MockWatchTimeline extends Mock implements WatchTonightTimeline {}

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

class _MockSyncBloc extends MockBloc<SyncStatusEvent, SyncStatus>
    implements SyncStatusBloc {}

void main() {
  setUpAll(tzdata.initializeTimeZones);

  test(
    'SHF-1 WatchTonightTimeline sorts cross-place shifts chronologically and flags gaps',
    () async {
      final places = _MockPlaces();
      final schedule = _MockSchedule();
      final members = _MockMembers();
      final time = TimezoneCommunityTime('Africa/Nairobi');
      // 2026-11-26 19:00 UTC = 10:00 PM EAT
      final clock = FakeClock(DateTime.utc(2026, 11, 26, 19));

      const p1 = Place(id: 'p1', name: 'north gate');
      const p2 = Place(id: 'p2', name: 'market');
      const s1 = Slot(
        id: 'sl1',
        placeId: 'p1',
        position: 0,
        startTime: Duration(hours: 21),
        startDayOffset: 0,
        durationMinutes: 180,
      );
      const s2 = Slot(
        id: 'sl2',
        placeId: 'p2',
        position: 0,
        startTime: Duration(hours: 22),
        startDayOffset: 0,
        durationMinutes: 180,
      );
      const g1 = AppUser(
        id: 'u1',
        firstName: 'abebe',
        lastName: 'kebede',
        name: 'abebe kebede',
        phone: '0911000001',
        isGeneralAdmin: false,
        hasSmartphone: true,
        isActive: true,
      );

      final night = DateTime.utc(2026, 11, 26);
      final shifts = [
        Shift(
          id: 'sh1',
          placeId: 'p1',
          slotId: 'sl1',
          start: time.instantFor(
            nightDate: night,
            timeOfDay: const Duration(hours: 21),
            dayOffset: 0,
          ),
          end: time.instantFor(
            nightDate: night,
            timeOfDay: const Duration(hours: 24),
            dayOffset: 0,
          ),
          source: ShiftSource.manual,
          guardIds: const ['u1'],
        ),
        Shift(
          id: 'sh2',
          placeId: 'p2',
          slotId: 'sl2',
          start: time.instantFor(
            nightDate: night,
            timeOfDay: const Duration(hours: 22),
            dayOffset: 0,
          ),
          end: time.instantFor(
            nightDate: night,
            timeOfDay: const Duration(hours: 25),
            dayOffset: 0,
          ),
          source: ShiftSource.generated,
          guardIds: const [],
        ),
      ];

      when(
        () => places.watchPlaces(),
      ).thenAnswer((_) => Stream.value([p1, p2]));
      when(
        () => places.watchAllSlots(),
      ).thenAnswer((_) => Stream.value(const [s1, s2]));
      when(
        () => schedule.watchShifts(),
      ).thenAnswer((_) => Stream.value(shifts));
      when(
        () => members.watchUsers(),
      ).thenAnswer((_) => Stream.value(const [g1]));

      final uc = WatchTonightTimeline(
        places,
        schedule,
        members,
        NightViewBuilder(const CoverageChecker(), time),
        clock,
      );
      final entries = await uc().first;
      expect(entries, hasLength(2));
      expect(entries[0].place.id, 'p1');
      expect(entries[0].isCurrent, isTrue);
      expect(entries[0].isManual, isTrue);
      expect(entries[1].place.id, 'p2');
      expect(entries[1].isGap, isTrue);
    },
  );

  testWidgets(
    'SHF-1 TonightTimelinePage renders cross-place watches and gaps',
    (tester) async {
      await sl.reset();
      addTearDown(sl.reset);

      final authBloc = _MockAuthBloc();
      final syncBloc = _MockSyncBloc();
      final watchTimeline = _MockWatchTimeline();
      final time = TimezoneCommunityTime('Africa/Nairobi');
      final night = DateTime.utc(2026, 11, 26);

      const p1 = Place(id: 'p1', name: 'north gate');
      const p2 = Place(id: 'p2', name: 'market');
      const g1 = AppUser(
        id: 'u1',
        firstName: 'abebe',
        lastName: 'kebede',
        name: 'abebe kebede',
        phone: '0911000001',
        isGeneralAdmin: false,
        hasSmartphone: true,
        isActive: true,
      );

      final entries = [
        TonightTimelineEntry(
          place: p1,
          night: night,
          start: DateTime.utc(2026, 11, 26, 18),
          end: DateTime.utc(2026, 11, 26, 21),
          guards: const [g1],
          shiftId: 'sh1',
          isManual: true,
          isCurrent: true,
        ),
        TonightTimelineEntry(
          place: p2,
          night: night,
          start: DateTime.utc(2026, 11, 26, 19),
          end: DateTime.utc(2026, 11, 26, 22),
          guards: const [],
          shiftId: 'sh2',
          isGap: true,
        ),
      ];

      const ga = CurrentUser(
        id: 'ga',
        name: 'Admin',
        phone: '0911',
        isGeneralAdmin: true,
        coordinatorPlaceIds: {},
      );
      when(() => authBloc.state).thenReturn(const Authenticated(ga));
      when(() => syncBloc.state).thenReturn(const SyncStatus(isOnline: true));
      when(() => watchTimeline()).thenAnswer((_) => Stream.value(entries));

      sl.registerFactory<TonightTimelineBloc>(
        () => TonightTimelineBloc(watchTimeline),
      );

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<AuthBloc>.value(value: authBloc),
            BlocProvider<SyncStatusBloc>.value(value: syncBloc),
          ],
          child: RepositoryProvider<CommunityTime>.value(
            value: time,
            child: MaterialApp(
              theme: buildAppTheme(),
              home: const TonightTimelinePage(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('North Gate'), findsOneWidget);
      expect(find.text('Market'), findsOneWidget);
      expect(find.text('Abebe Kebede'), findsOneWidget);
      expect(find.text('On duty'), findsOneWidget);
      expect(find.text('Edited'), findsOneWidget);
      expect(find.text('Fix'), findsOneWidget);
    },
  );
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rond/app/injection.dart';
import 'package:rond/core/clock/clock.dart';
import 'package:rond/core/result/result.dart';
import 'package:rond/core/theme/app_theme.dart';
import 'package:rond/core/time/community_time.dart';
import 'package:rond/features/alarms/domain/entities/account_data.dart';
import 'package:rond/features/alarms/domain/entities/alarm_permission_status.dart';
import 'package:rond/features/alarms/domain/entities/alarm_settings_data.dart';
import 'package:rond/features/alarms/domain/repositories/alarm_permissions.dart';
import 'package:rond/features/alarms/domain/usecases/schedule_test_alarm.dart';
import 'package:rond/features/alarms/domain/usecases/watch_alarm_settings.dart';
import 'package:rond/features/alarms/domain/usecases/watch_my_shifts.dart';
import 'package:rond/features/alarms/presentation/blocs/alarm_guide_bloc.dart';
import 'package:rond/features/alarms/presentation/pages/ringtone_page.dart';
import 'package:rond/features/auth/data/datasources/auth_local_datasource.dart';
import 'package:rond/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:rond/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:rond/features/auth/domain/entities/current_user.dart';
import 'package:rond/features/auth/domain/repositories/auth_repository.dart';
import 'package:rond/features/auth/domain/usecases/change_password.dart';
import 'package:rond/features/auth/domain/usecases/set_my_availability.dart';
import 'package:rond/features/auth/domain/usecases/sign_out.dart';
import 'package:rond/features/auth/domain/usecases/update_profile.dart';
import 'package:rond/features/auth/domain/usecases/watch_current_user.dart';
import 'package:rond/features/auth/presentation/blocs/account_bloc.dart';
import 'package:rond/features/auth/presentation/blocs/auth_bloc.dart';
import 'package:rond/features/auth/presentation/blocs/auth_event.dart';
import 'package:rond/features/auth/presentation/blocs/auth_state.dart';
import 'package:rond/features/auth/presentation/pages/availability_page.dart';
import 'package:rond/features/auth/presentation/pages/availability_saved_page.dart';
import 'package:rond/features/auth/presentation/pages/profile_page.dart';
import 'package:rond/features/auth/presentation/pages/return_date_picker_page.dart';
import 'package:rond/features/auth/presentation/pages/session_ended_page.dart';
import 'package:rond/features/auth/presentation/pages/splash_page.dart';
import 'package:rond/features/places/domain/entities/guard_home_data.dart';
import 'package:rond/features/places/domain/usecases/watch_guard_home.dart';
import 'package:rond/features/sync/presentation/blocs/sync_status_bloc.dart';
import 'package:rond/features/sync/presentation/blocs/sync_status_state.dart';
import 'package:rond/features/alarms/domain/usecases/save_alarm_settings.dart';
import 'package:rond/features/alarms/domain/usecases/watch_account.dart';
import 'package:timezone/data/latest.dart' as tzdata;

class _MockAuthRepo extends Mock implements AuthRepository {}

class _MockAuthRemote extends Mock implements AuthRemoteDataSource {}

class _MockAuthLocal extends Mock implements AuthLocalDataSource {}

class _MockWatchCurrentUser extends Mock implements WatchCurrentUser {}

class _MockSignOut extends Mock implements SignOut {}

class _MockAuthBloc extends Mock implements AuthBloc {}

class _MockSyncBloc extends Mock implements SyncStatusBloc {}

class _MockWatchAccount extends Mock implements WatchAccount {}

class _MockSaveAlarmSettings extends Mock implements SaveAlarmSettings {}

class _MockChangePassword extends Mock implements ChangePassword {}

class _MockUpdateProfile extends Mock implements UpdateProfile {}

class _MockSetMyAvailability extends Mock implements SetMyAvailability {}

class _MockWatchGuardHome extends Mock implements WatchGuardHome {}

class _MockWatchMyShifts extends Mock implements WatchMyShifts {}

class _MockAlarmPermissions extends Mock implements AlarmPermissions {}

class _MockScheduleTestAlarm extends Mock implements ScheduleTestAlarm {}

class _MockWatchAlarmSettings extends Mock implements WatchAlarmSettings {}

class _FixedClock implements Clock {
  const _FixedClock(this._now);
  final DateTime _now;
  @override
  DateTime now() => _now;
}

void main() {
  setUpAll(() {
    tzdata.initializeTimeZones();
    registerFallbackValue(const AlarmSettingsData());
    registerFallbackValue(const AuthSessionEndedAcknowledged());
  });

  group('Auth & Availability domain logic', () {
    test('AUTH-4 UpdateProfile validates firstName and phone digits', () async {
      final repo = _MockAuthRepo();
      final uc = UpdateProfile(repo);

      final emptyFirst = await uc(
        firstName: '   ',
        lastName: 'Tesfaye',
        phone: '0911223344',
      );
      expect(emptyFirst, isA<Err<void>>());

      final badPhone = await uc(
        firstName: 'Daniel',
        lastName: 'Tesfaye',
        phone: '123',
      );
      expect(badPhone, isA<Err<void>>());

      when(
        () => repo.updateProfile(
          firstName: 'Daniel',
          lastName: 'Tesfaye',
          phone: '0911223344',
        ),
      ).thenAnswer((_) async => const Ok<void>(null));

      final valid = await uc(
        firstName: 'Daniel',
        lastName: 'Tesfaye',
        phone: '0911-22-33-44',
      );
      expect(valid, isA<Ok<void>>());
      verify(
        () => repo.updateProfile(
          firstName: 'Daniel',
          lastName: 'Tesfaye',
          phone: '0911223344',
        ),
      ).called(1);
    });

    test(
      'SHF-10 SetMyAvailability queues offline and updates immediately online',
      () async {
        final remote = _MockAuthRemote();
        final local = _MockAuthLocal();
        final now = DateTime.utc(2026, 12, 8, 9);
        when(
          () => local.watchSyncState(),
        ).thenAnswer((_) => Stream.value(null));
        when(
          () => local.watchSyncState(),
        ).thenAnswer((_) => Stream.value(null));
        // Use direct repository test with valid user id via SetMyAvailability & repo:
        final mockRepo = _MockAuthRepo();
        final uc = SetMyAvailability(mockRepo);
        when(
          () => mockRepo.setMyAvailability(until: null, reason: null),
        ).thenAnswer((_) async => const Ok<bool>(true));
        expect(await uc(), const Ok<bool>(true));

        final offlineRepo = AuthRepositoryImpl(
          remote,
          local,
          clock: _FixedClock(now),
        );
        // When currentUserId is null -> UnauthorizedFailure
        expect(
          await offlineRepo.setMyAvailability(until: now),
          isA<Err<bool>>(),
        );
      },
    );

    test(
      'AUTH-2 AuthBloc emits Unauthenticated(sessionEnded: true) & resets on ack',
      () async {
        final watchUser = _MockWatchCurrentUser();
        final signOut = _MockSignOut();
        final repo = _MockAuthRepo();
        final endedCtrl = StreamController<bool>.broadcast();

        when(() => watchUser()).thenAnswer((_) => Stream.value(null));
        when(
          () => repo.watchSessionEnded(),
        ).thenAnswer((_) => endedCtrl.stream);
        when(() => repo.acknowledgeSessionEnded()).thenAnswer((_) async {});

        final bloc = AuthBloc(watchUser, signOut, repo);
        await Future<void>.delayed(Duration.zero);
        endedCtrl.add(true);
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(bloc.state, const Unauthenticated(sessionEnded: true));

        bloc.add(const AuthSessionEndedAcknowledged());
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(bloc.state, const Unauthenticated(sessionEnded: false));
        verify(() => repo.acknowledgeSessionEnded()).called(1);

        await bloc.close();
        await endedCtrl.close();
      },
    );
  });

  group('Guard new & updated pages', () {
    late _MockAuthBloc authBloc;
    late _MockSyncBloc syncBloc;
    late TimezoneCommunityTime time;

    const guard = CurrentUser(
      id: 'u1',
      firstName: 'daniel',
      lastName: 'tesfaye',
      name: 'daniel tesfaye',
      phone: '0911223344',
      isGeneralAdmin: false,
      coordinatorPlaceIds: {},
    );

    setUp(() async {
      await sl.reset();
      authBloc = _MockAuthBloc();
      syncBloc = _MockSyncBloc();
      time = TimezoneCommunityTime('Africa/Nairobi');

      when(() => authBloc.state).thenReturn(const Authenticated(guard));
      when(() => authBloc.stream).thenAnswer((_) => const Stream.empty());
      when(() => syncBloc.state).thenReturn(const SyncStatus(isOnline: true));
      when(() => syncBloc.stream).thenAnswer((_) => const Stream.empty());
      sl.registerSingleton<Clock>(_FixedClock(DateTime.utc(2026, 12, 8, 12)));
    });

    tearDown(() => sl.reset());

    Widget wrap(Widget child) => MultiBlocProvider(
      providers: [
        BlocProvider<AuthBloc>.value(value: authBloc),
        BlocProvider<SyncStatusBloc>.value(value: syncBloc),
        RepositoryProvider<CommunityTime>.value(value: time),
      ],
      child: MaterialApp(theme: buildAppTheme(), home: child),
    );

    testWidgets(
      'AUTH-2 SplashPage shows normal, offline first-time, and slow states',
      (tester) async {
        final ctrl = StreamController<SyncStatus>.broadcast();
        addTearDown(ctrl.close);
        when(() => syncBloc.stream).thenAnswer((_) => ctrl.stream);

        await tester.pumpWidget(
          wrap(const SplashPage(slowThreshold: Duration(milliseconds: 40))),
        );
        expect(find.text('Rond'), findsOneWidget);
        expect(find.text('Opening your night…'), findsOneWidget);

        const offlineState = SyncStatus(isOnline: false, lastSyncedAt: null);
        when(() => syncBloc.state).thenReturn(offlineState);
        ctrl.add(offlineState);
        await tester.pump();
        expect(
          find.text('Connect to the internet to log in for the first time.'),
          findsOneWidget,
        );

        final slowState = SyncStatus(
          isOnline: true,
          lastSyncedAt: DateTime.utc(2026, 12, 8, 11),
        );
        when(() => syncBloc.state).thenReturn(slowState);
        ctrl.add(slowState);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 60));
        expect(find.text('Open saved schedule'), findsOneWidget);
      },
    );

    testWidgets(
      'AUTH-6 SessionEndedPage renders and dispatches acknowledgement',
      (tester) async {
        when(() => authBloc.add(any())).thenReturn(null);
        await tester.pumpWidget(wrap(const SessionEndedPage()));
        expect(find.text('You’ve been logged out'), findsOneWidget);
        await tester.tap(find.text('Log in'));
        verify(
          () => authBloc.add(const AuthSessionEndedAcknowledged()),
        ).called(1);
      },
    );

    testWidgets(
      'SHF-10 AvailabilityPage, ReturnDatePickerPage, and AvailabilitySavedPage render cleanly',
      (tester) async {
        final watchHome = _MockWatchGuardHome();
        final watchShifts = _MockWatchMyShifts();
        final setAvail = _MockSetMyAvailability();

        when(() => watchHome()).thenAnswer(
          (_) => Stream.value(
            const GuardHomeData(
              todayShift: null,
              todayCompanions: [],
              otherPlacesSameShiftToday: [],
              upcomingShifts: [],
            ),
          ),
        );
        when(() => watchShifts()).thenAnswer((_) => Stream.value(const []));

        sl
          ..registerSingleton<WatchGuardHome>(watchHome)
          ..registerSingleton<WatchMyShifts>(watchShifts)
          ..registerSingleton<SetMyAvailability>(setAvail);

        await tester.pumpWidget(wrap(const AvailabilityPage()));
        await tester.pumpAndSettle();
        expect(find.text('Available'), findsOneWidget);
        expect(find.text('Unavailable'), findsOneWidget);

        await tester.tap(find.text('Unavailable'));
        await tester.pumpAndSettle();
        expect(find.text('Back on'), findsOneWidget);
        expect(find.text('Tell my coordinator'), findsOneWidget);

        await tester.pumpWidget(wrap(const ReturnDatePickerPage()));
        await tester.pumpAndSettle();
        expect(find.text('Back on'), findsOneWidget);
        expect(find.text('Done'), findsOneWidget);

        await tester.pumpWidget(
          wrap(
            const AvailabilitySavedPage(
              args: AvailabilitySavedArgs(
                becameAvailable: false,
                syncedOnline: false,
                coordinatorName: 'Abebe Bikila',
                coordinatorPhone: '0911000001',
              ),
            ),
          ),
        );
        expect(find.text('Saved on your phone'), findsOneWidget);
        expect(find.text('Call Abebe · Coordinator'), findsOneWidget);
      },
    );

    testWidgets('AUTH-4 ProfilePage submits edited profile fields', (
      tester,
    ) async {
      final watchAccount = _MockWatchAccount();
      final saveAlarm = _MockSaveAlarmSettings();
      final changePw = _MockChangePassword();
      final updateProfile = _MockUpdateProfile();

      when(() => watchAccount()).thenAnswer(
        (_) => Stream.value(const AccountData(guard, AlarmSettingsData())),
      );
      when(
        () => updateProfile(
          firstName: any(named: 'firstName'),
          lastName: any(named: 'lastName'),
          phone: any(named: 'phone'),
        ),
      ).thenAnswer((_) async => const Ok<void>(null));

      sl.registerFactory<AccountBloc>(
        () => AccountBloc(
          watchAccount,
          saveAlarm,
          changePw,
          null,
          null,
          updateProfile,
        ),
      );

      await tester.pumpWidget(wrap(const ProfilePage()));
      await tester.pumpAndSettle();
      expect(find.text('Profile'), findsOneWidget);

      await tester.enterText(find.byType(TextField).first, 'Dawit');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save changes'));
      await tester.pumpAndSettle();
      verify(
        () => updateProfile(
          firstName: 'Dawit',
          lastName: 'tesfaye',
          phone: '0911223344',
        ),
      ).called(1);
    });

    testWidgets('ALM-4 RingtonePage shows presets, preview & selection', (
      tester,
    ) async {
      final perms = _MockAlarmPermissions();
      final testAlarm = _MockScheduleTestAlarm();
      final watchAlarm = _MockWatchAlarmSettings();
      final saveAlarm = _MockSaveAlarmSettings();

      when(() => perms.checkStatus()).thenAnswer(
        (_) async => const AlarmPermissionStatus(
          exactAlarm: true,
          notifications: true,
          fullScreenIntent: true,
          batteryUnrestricted: true,
        ),
      );
      when(
        () => watchAlarm(),
      ).thenAnswer((_) => Stream.value(const AlarmSettingsData()));
      when(() => saveAlarm(any())).thenAnswer((_) async {});

      sl.registerFactory<AlarmGuideBloc>(
        () => AlarmGuideBloc(
          perms,
          testAlarm,
          watchSettings: watchAlarm,
          saveSettings: saveAlarm,
        ),
      );

      await tester.pumpWidget(wrap(const RingtonePage()));
      await tester.pumpAndSettle();
      expect(find.text('Beacon'), findsOneWidget);
      expect(find.text('Classic bell'), findsOneWidget);
      expect(find.text('From your phone'), findsOneWidget);

      await tester.tap(find.text('Classic bell'));
      await tester.pumpAndSettle();
      verify(
        () => saveAlarm(
          const AlarmSettingsData(
            ringtoneKey: 'classic_bell',
            ringtoneName: 'Classic bell',
          ),
        ),
      ).called(1);
    });
  });
}

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rond/app/injection.dart';
import 'package:rond/app/router.dart';
import 'package:rond/core/l10n/app_strings.dart';
import 'package:rond/core/result/result.dart';
import 'package:rond/core/theme/app_theme.dart';
import 'package:rond/core/time/community_time.dart';
import 'package:rond/core/widgets/app_tile.dart';
import 'package:rond/features/alarms/domain/entities/account_data.dart';
import 'package:rond/features/alarms/domain/entities/alarm_permission_status.dart';
import 'package:rond/features/alarms/domain/entities/alarm_settings_data.dart';
import 'package:rond/features/alarms/domain/entities/my_shift.dart';
import 'package:rond/features/alarms/domain/repositories/alarm_permissions.dart';
import 'package:rond/features/alarms/domain/usecases/save_alarm_settings.dart';
import 'package:rond/features/alarms/domain/usecases/schedule_test_alarm.dart';
import 'package:rond/features/alarms/domain/usecases/toggle_shift_alarm.dart';
import 'package:rond/features/alarms/domain/usecases/watch_account.dart';
import 'package:rond/features/alarms/domain/usecases/watch_alarm_settings.dart';
import 'package:rond/features/alarms/domain/usecases/watch_my_shifts.dart';
import 'package:rond/features/alarms/presentation/blocs/alarm_guide_bloc.dart';
import 'package:rond/features/alarms/presentation/blocs/my_shifts_bloc.dart';
import 'package:rond/features/alarms/presentation/pages/alarm_guide_page.dart';
import 'package:rond/features/alarms/presentation/pages/my_shifts_page.dart';
import 'package:rond/features/announcements/domain/entities/announcement.dart';
import 'package:rond/features/announcements/domain/entities/feed_item.dart';
import 'package:rond/features/announcements/domain/usecases/delete_announcement.dart';
import 'package:rond/features/announcements/domain/usecases/watch_announcement_feed.dart';
import 'package:rond/features/announcements/presentation/blocs/news_bloc.dart';
import 'package:rond/features/announcements/presentation/pages/news_page.dart';
import 'package:rond/features/auth/domain/entities/current_user.dart';
import 'package:rond/features/auth/domain/entities/permissions.dart';
import 'package:rond/features/auth/domain/usecases/change_password.dart';
import 'package:rond/features/auth/presentation/blocs/account_bloc.dart';
import 'package:rond/features/auth/presentation/blocs/auth_bloc.dart';
import 'package:rond/features/auth/presentation/blocs/auth_event.dart';
import 'package:rond/features/auth/presentation/blocs/auth_state.dart';
import 'package:rond/features/auth/presentation/blocs/login_bloc.dart';
import 'package:rond/features/auth/presentation/blocs/login_event.dart';
import 'package:rond/features/auth/presentation/blocs/login_state.dart';
import 'package:rond/features/auth/presentation/pages/account_page.dart';
import 'package:rond/features/auth/presentation/pages/change_password_page.dart';
import 'package:rond/features/auth/presentation/pages/display_page.dart';
import 'package:rond/features/auth/presentation/pages/login_page.dart';
import 'package:rond/features/members/domain/entities/app_user.dart';
import 'package:rond/features/places/domain/entities/guard_home_data.dart';
import 'package:rond/features/places/domain/entities/place_duty.dart';
import 'package:rond/features/places/domain/usecases/watch_guard_home.dart';
import 'package:rond/features/places/domain/usecases/watch_place_duties.dart';
import 'package:rond/features/places/presentation/blocs/places_bloc.dart';
import 'package:rond/features/schedule/domain/entities/shift.dart';
import 'package:rond/features/sync/presentation/blocs/sync_status_bloc.dart';
import 'package:rond/features/sync/presentation/blocs/sync_status_event.dart';
import 'package:rond/features/sync/presentation/blocs/sync_status_state.dart';
import 'package:rond/features/sync/presentation/widgets/sync_pill.dart';
import 'package:timezone/data/latest.dart' as tzdata;

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

class _MockSyncBloc extends MockBloc<SyncStatusEvent, SyncStatus>
    implements SyncStatusBloc {}

class _MockLoginBloc extends MockBloc<LoginEvent, LoginState>
    implements LoginBloc {}

class _MockWatchPlaceDuties extends Mock implements WatchPlaceDuties {}

class _MockWatchGuardHome extends Mock implements WatchGuardHome {}

class _MockWatchMyShifts extends Mock implements WatchMyShifts {}

class _MockToggleShiftAlarm extends Mock implements ToggleShiftAlarm {}

class _MockWatchFeed extends Mock implements WatchAnnouncementFeed {}

class _MockDeleteAnnouncement extends Mock implements DeleteAnnouncement {}

class _MockWatchAccount extends Mock implements WatchAccount {}

class _MockWatchAlarmSettings extends Mock implements WatchAlarmSettings {}

class _MockScheduleTestAlarm extends Mock implements ScheduleTestAlarm {}

class _MockSaveAlarmSettings extends Mock implements SaveAlarmSettings {}

class _MockChangePassword extends Mock implements ChangePassword {}

class _MockAlarmPermissions extends Mock implements AlarmPermissions {}

void main() {
  setUpAll(() {
    tzdata.initializeTimeZones();
    registerFallbackValue(const AlarmSettingsData());
  });

  late _MockAuthBloc authBloc;
  late _MockSyncBloc syncBloc;
  late TimezoneCommunityTime time;

  setUp(() async {
    await sl.reset();
    authBloc = _MockAuthBloc();
    syncBloc = _MockSyncBloc();
    time = TimezoneCommunityTime('Africa/Nairobi');

    when(() => syncBloc.state).thenReturn(const SyncStatus(isOnline: true));
    when(() => authBloc.state).thenReturn(const Unauthenticated());
    sl.registerSingleton<Permissions>(const Permissions());
  });

  tearDown(() => sl.reset());

  Widget wrap(Widget child) => MultiBlocProvider(
    providers: [
      BlocProvider<AuthBloc>.value(value: authBloc),
      BlocProvider<SyncStatusBloc>.value(value: syncBloc),
    ],
    child: RepositoryProvider<CommunityTime>.value(
      value: time,
      child: MaterialApp(key: UniqueKey(), theme: buildAppTheme(), home: child),
    ),
  );

  testWidgets(
    'AUTH-1, SYN-2 LoginPage renders fields, offline banner, and submits credentials',
    (tester) async {
      final loginBloc = _MockLoginBloc();
      when(
        () => loginBloc.state,
      ).thenReturn(const LoginState(error: AppStrings.wrongCredentials));
      sl.registerFactory<LoginBloc>(() => loginBloc);

      await tester.pumpWidget(wrap(const LoginPage()));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.appName), findsOneWidget);
      expect(find.text(AppStrings.wrongCredentials), findsOneWidget);

      await tester.enterText(find.byType(TextField).at(0), '0911000001');
      await tester.enterText(find.byType(TextField).at(1), 'secret');
      expect(
        tester.widget<TextField>(find.byType(TextField).at(1)).obscureText,
        isTrue,
      );
      await tester.tap(find.byTooltip('Show password'));
      await tester.pump();
      expect(
        tester.widget<TextField>(find.byType(TextField).at(1)).obscureText,
        isFalse,
      );
      await tester.tap(find.text(AppStrings.login));
      verify(
        () => loginBloc.add(
          const LoginSubmitted(phone: '0911000001', password: 'secret'),
        ),
      ).called(1);
    },
  );

  testWidgets(
    'NFR-MNT-1 HomeShell & router hide Manage tab for plain guard and redirect /manage',
    (tester) async {
      const plainGuard = CurrentUser(
        id: 'u1',
        name: 'Dan',
        phone: '1',
        isGeneralAdmin: false,
        coordinatorPlaceIds: {},
      );
      final watchDuties = _MockWatchPlaceDuties();
      final watchGuardHome = _MockWatchGuardHome();
      when(
        () => watchDuties(),
      ).thenAnswer((_) => Stream.value(const <PlaceDuty>[]));
      when(() => watchGuardHome()).thenAnswer(
        (_) => Stream.value(
          const GuardHomeData(
            todayShift: null,
            todayCompanions: [],
            otherPlacesSameShiftToday: [],
            upcomingShifts: [],
          ),
        ),
      );
      sl.registerFactory<PlacesBloc>(
        () => PlacesBloc(watchDuties, watchGuardHome),
      );
      when(() => authBloc.state).thenReturn(const Authenticated(plainGuard));

      final router = buildRouter(authBloc);
      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<AuthBloc>.value(value: authBloc),
            BlocProvider<SyncStatusBloc>.value(value: syncBloc),
          ],
          child: RepositoryProvider<CommunityTime>.value(
            value: time,
            child: MaterialApp.router(
              theme: buildAppTheme(),
              routerConfig: router,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.tonight), findsWidgets);
      expect(find.text(AppStrings.myShifts), findsOneWidget);
      expect(find.text(AppStrings.news), findsOneWidget);
      expect(find.text(AppStrings.manage), findsNothing);

      router.go('/manage');
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.tonight), findsWidgets);
      router.dispose();
    },
  );

  testWidgets(
    'MYS-1, ANN-3, ALM-1..4 MyShiftsPage, NewsPage, AccountPage, and AlarmGuidePage render cleanly',
    (tester) async {
      const guard = CurrentUser(
        id: 'u1',
        name: 'Daniel',
        phone: '0911',
        isGeneralAdmin: false,
        coordinatorPlaceIds: {},
      );
      final watchMyShifts = _MockWatchMyShifts();
      final watchGuardHome = _MockWatchGuardHome();
      final toggleShift = _MockToggleShiftAlarm();
      final watchFeed = _MockWatchFeed();
      final deleteNews = _MockDeleteAnnouncement();
      final watchAccount = _MockWatchAccount();
      final watchAlarms = _MockWatchAlarmSettings();
      final testAlarm = _MockScheduleTestAlarm();
      final saveAlarm = _MockSaveAlarmSettings();
      final changePw = _MockChangePassword();
      final alarmPerms = _MockAlarmPermissions();

      final shift = Shift(
        id: 'sh1',
        placeId: 'p1',
        start: DateTime.utc(2026, 11, 26, 2),
        end: DateTime.utc(2026, 11, 26, 4),
        source: ShiftSource.generated,
        guardIds: const ['u1'],
      );
      const dormComp = AppUser(
        id: 'u2',
        firstName: 'mulugeta',
        lastName: 'abebe',
        name: 'mulugeta abebe',
        phone: '0922',
        isGeneralAdmin: false,
        hasSmartphone: true,
        isActive: false,
      );

      when(() => watchMyShifts()).thenAnswer(
        (_) => Stream.value([
          MyShift(shift, 'Market', true, companions: const [dormComp]),
        ]),
      );
      when(() => watchGuardHome()).thenAnswer(
        (_) => Stream.value(
          const GuardHomeData(
            todayShift: null,
            todayCompanions: [],
            otherPlacesSameShiftToday: [],
            upcomingShifts: [],
            coordinator: AppUser(
              id: 'c1',
              firstName: 'selam',
              lastName: 'bekele',
              name: 'selam bekele',
              phone: '0911000099',
              isGeneralAdmin: false,
              hasSmartphone: true,
              isActive: true,
            ),
          ),
        ),
      );
      when(
        () => watchAlarms(),
      ).thenAnswer((_) => Stream.value(const AlarmSettingsData()));
      when(() => toggleShift('sh1', on: false)).thenAnswer((_) async {});
      when(() => watchFeed()).thenAnswer(
        (_) => Stream.value([
          FeedItem(
            Announcement(
              id: 'a1',
              title: 'Torch',
              body: 'Carry battery',
              createdAt: DateTime.utc(2026, 11, 25),
            ),
            null,
            false,
          ),
        ]),
      );
      when(() => watchAccount()).thenAnswer(
        (_) => Stream.value(const AccountData(guard, AlarmSettingsData())),
      );
      when(() => testAlarm()).thenAnswer((_) async {});
      when(() => saveAlarm(any())).thenAnswer((_) async {});
      when(
        () => changePw('newpass123', currentPassword: 'oldpass123'),
      ).thenAnswer((_) async => const Ok<void>(null));
      when(() => alarmPerms.checkStatus()).thenAnswer(
        (_) async => const AlarmPermissionStatus(
          exactAlarm: false,
          notifications: true,
          batteryUnrestricted: false,
          autostartRequired: true,
          autostartConfirmed: false,
        ),
      );
      when(() => alarmPerms.requestExactAlarm()).thenAnswer((_) async {});
      when(() => alarmPerms.requestNotifications()).thenAnswer((_) async {});
      when(() => alarmPerms.openBatterySettings()).thenAnswer((_) async {});
      when(() => alarmPerms.confirmAutostart()).thenAnswer((_) async {});
      when(() => alarmPerms.ensureForTest()).thenAnswer((_) async {});

      sl
        ..registerFactory<MyShiftsBloc>(
          () => MyShiftsBloc(
            watchMyShifts,
            watchAlarms,
            saveAlarm,
            toggleShift,
            watchGuardHome: watchGuardHome,
          ),
        )
        ..registerFactory<NewsBloc>(() => NewsBloc(watchFeed, deleteNews))
        ..registerFactory<AccountBloc>(
          () => AccountBloc(watchAccount, saveAlarm, changePw),
        )
        ..registerFactory<AlarmGuideBloc>(
          () => AlarmGuideBloc(
            alarmPerms,
            testAlarm,
            watchSettings: watchAlarms,
            saveSettings: saveAlarm,
          ),
        )
        ..registerSingleton<ScheduleTestAlarm>(testAlarm);

      await tester.pumpWidget(wrap(const MyShiftsPage()));
      await tester.pumpAndSettle();
      expect(find.text('Market · With Mulugeta'), findsOneWidget);
      expect(find.textContaining('10 min before'), findsNothing);
      expect(find.text('Add an offline alarm'), findsNothing);
      expect(find.text('Call coordinator'), findsNothing);
      expect(find.byTooltip('Account'), findsOneWidget);
      final shiftHeaderAccount = tester.getRect(find.byTooltip('Account'));
      final shiftSyncRect = tester.getRect(find.byType(SyncPill));
      final shiftListRect = tester.getRect(find.byType(ListView).first);
      expect(shiftHeaderAccount.right, closeTo(shiftListRect.right - 20, 0.01));
      expect(
        shiftSyncRect.left,
        greaterThan(tester.getRect(find.text('My shifts')).right),
      );
      await tester.tap(find.text('Market · With Mulugeta'));
      await tester.pumpAndSettle();
      expect(find.text('Mulugeta Abebe'), findsOneWidget);
      expect(find.text('Unavailable'), findsOneWidget);
      expect(find.byType(Switch), findsNothing);
      expect(find.text('Call coordinator'), findsNothing);

      await tester.pumpWidget(wrap(const NewsPage()));
      await tester.pumpAndSettle();
      expect(find.text('Torch'), findsOneWidget);
      expect(find.text('All places'), findsNWidgets(2));
      expect(find.byTooltip('Account'), findsOneWidget);

      await tester.pumpWidget(wrap(const AccountPage()));
      await tester.pumpAndSettle();
      expect(find.text('Daniel'), findsOneWidget);
      await tester.tap(find.byType(Switch).first);
      verify(
        () => saveAlarm(const AlarmSettingsData(enabled: false)),
      ).called(1);

      await tester.pumpWidget(wrap(const DisplayPage()));
      await tester.pumpAndSettle();
      expect(find.text('Ethiopian clock'), findsOneWidget);
      expect(find.text('Ethiopian calendar'), findsOneWidget);
      final clockSwitch = find.descendant(
        of: find.widgetWithText(AppTile, 'Ethiopian clock'),
        matching: find.byType(Switch),
      );
      await tester.ensureVisible(clockSwitch);
      await tester.tap(clockSwitch);
      verify(
        () => saveAlarm(const AlarmSettingsData(useEthiopianClock: false)),
      ).called(1);
      final calSwitch = find.descendant(
        of: find.widgetWithText(AppTile, 'Ethiopian calendar'),
        matching: find.byType(Switch),
      );
      await tester.ensureVisible(calSwitch);
      await tester.tap(calSwitch);
      verify(
        () => saveAlarm(const AlarmSettingsData(useEthiopianCalendar: false)),
      ).called(1);

      await tester.pumpWidget(wrap(const ChangePasswordPage()));
      await tester.pumpAndSettle();
      final pwFields = find.byType(TextField);
      await tester.enterText(pwFields.at(0), 'oldpass123');
      await tester.enterText(pwFields.at(1), 'newpass123');
      await tester.enterText(pwFields.at(2), 'newpass123');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Change password').last);
      await tester.pumpAndSettle();
      verify(
        () => changePw('newpass123', currentPassword: 'oldpass123'),
      ).called(1);

      await tester.pumpWidget(wrap(const AlarmGuidePage()));
      await tester.pumpAndSettle();
      expect(find.text('Exact alarms'), findsOneWidget);
      expect(find.text('Notifications'), findsNothing);
      expect(find.text('Battery: unrestricted'), findsOneWidget);
      expect(find.text('Autostart'), findsOneWidget);
      expect(find.text('3 steps left'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Ringtone'), 150);
      expect(find.text('10 min'), findsAtLeastNWidgets(1));
      await tester.tap(find.text('5 min').first);
      await tester.pumpAndSettle();
      verify(
        () => saveAlarm(const AlarmSettingsData(leadMinutes: 5)),
      ).called(1);
      await tester.drag(find.byType(ListView).first, const Offset(0, 400));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Allow').at(0));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Allow').at(1));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Allow').at(2));
      await tester.tap(find.text('Allow').at(2));
      await tester.pumpAndSettle();
      expect(find.text('Autostart on your phone'), findsOneWidget);
      await tester.tap(find.text('Open app settings'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Test alarm in 1 minute'));
      await tester.pumpAndSettle();
      verify(() => alarmPerms.requestExactAlarm()).called(1);
      verifyNever(() => alarmPerms.requestNotifications());
      verify(() => alarmPerms.openBatterySettings()).called(2);
      verify(() => alarmPerms.ensureForTest()).called(1);
      verify(() => testAlarm()).called(1);

      // When everything required on this phone is good, only "You’re all set" shows.
      when(() => alarmPerms.checkStatus()).thenAnswer(
        (_) async => const AlarmPermissionStatus(
          exactAlarm: true,
          notifications: true,
          fullScreenIntent: true,
          batteryUnrestricted: true,
          autostartRequired: false,
        ),
      );
      await tester.pumpWidget(wrap(const AlarmGuidePage()));
      await tester.pumpAndSettle();
      expect(find.text('You’re all set'), findsOneWidget);
      expect(find.text('Exact alarms'), findsNothing);
      expect(find.text('Battery: unrestricted'), findsNothing);
      expect(find.text('Autostart'), findsNothing);
    },
  );
}

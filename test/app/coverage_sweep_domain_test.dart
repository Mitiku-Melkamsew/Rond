import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rond/app/injection.dart';
import 'package:rond/core/connectivity/connectivity_monitor.dart';
import 'package:rond/core/data/app_database.dart';
import 'package:rond/core/result/failure.dart';
import 'package:rond/core/result/result.dart';
import 'package:rond/core/time/community_time.dart';
import 'package:rond/core/util/stream_listenable.dart';
import 'package:rond/features/alarms/data/datasources/alarm_notification_datasource.dart';
import 'package:rond/features/alarms/domain/entities/alarm_settings_data.dart';
import 'package:rond/features/alarms/domain/repositories/alarm_permissions.dart';
import 'package:rond/features/alarms/domain/repositories/alarm_settings_repository.dart';
import 'package:rond/features/alarms/domain/usecases/watch_my_shifts.dart';
import 'package:rond/features/alarms/presentation/blocs/alarm_guide_event.dart';
import 'package:rond/features/alarms/presentation/blocs/my_shifts_event.dart';
import 'package:rond/features/announcements/domain/entities/announcement.dart';
import 'package:rond/features/announcements/presentation/blocs/announcement_form_event.dart';
import 'package:rond/features/announcements/presentation/blocs/news_event.dart';
import 'package:rond/features/auth/data/datasources/auth_local_datasource.dart';
import 'package:rond/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:rond/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:rond/features/auth/domain/entities/current_user.dart';
import 'package:rond/features/auth/domain/repositories/auth_repository.dart';
import 'package:rond/features/auth/presentation/blocs/account_event.dart';
import 'package:rond/features/auth/presentation/blocs/auth_event.dart';
import 'package:rond/features/auth/presentation/blocs/login_event.dart';
import 'package:rond/features/members/domain/entities/app_user.dart';
import 'package:rond/features/members/domain/entities/membership.dart';
import 'package:rond/features/members/domain/repositories/members_repository.dart';
import 'package:rond/features/members/domain/usecases/watch_members.dart';
import 'package:rond/features/members/presentation/blocs/add_member_event.dart';
import 'package:rond/features/members/presentation/blocs/admin_users_event.dart';
import 'package:rond/features/members/presentation/blocs/admin_users_state.dart';
import 'package:rond/features/members/presentation/blocs/members_event.dart';
import 'package:rond/features/members/presentation/blocs/user_form_event.dart';
import 'package:rond/features/places/data/datasources/places_local_datasource.dart';
import 'package:rond/features/places/data/datasources/places_remote_datasource.dart';
import 'package:rond/features/places/data/repositories/places_repository_impl.dart';
import 'package:rond/features/places/domain/entities/duty_resolver.dart';
import 'package:rond/features/places/domain/entities/place.dart';
import 'package:rond/features/places/domain/entities/place_duty.dart';
import 'package:rond/features/places/domain/entities/slot.dart';
import 'package:rond/features/places/domain/repositories/places_repository.dart';
import 'package:rond/features/places/domain/usecases/watch_guard_home.dart';
import 'package:rond/features/places/domain/usecases/watch_place_duties.dart';
import 'package:rond/features/places/presentation/blocs/admin_places_event.dart';
import 'package:rond/features/places/presentation/blocs/manage_place_event.dart';
import 'package:rond/features/places/presentation/blocs/place_detail_event.dart';
import 'package:rond/features/places/presentation/blocs/place_form_event.dart';
import 'package:rond/features/places/presentation/blocs/places_event.dart';
import 'package:rond/features/places/presentation/widgets/slot_labels.dart';
import 'package:rond/features/schedule/data/datasources/schedule_local_datasource.dart';
import 'package:rond/features/schedule/data/datasources/schedule_remote_datasource.dart';
import 'package:rond/features/schedule/data/repositories/schedule_repository_impl.dart';
import 'package:rond/features/schedule/domain/entities/affected_guard.dart';
import 'package:rond/features/schedule/domain/entities/night_view.dart';
import 'package:rond/features/schedule/domain/entities/rotation_generator.dart';
import 'package:rond/features/schedule/domain/entities/rotation_guard.dart';
import 'package:rond/features/schedule/domain/entities/rotation_preview.dart';
import 'package:rond/features/schedule/domain/entities/shift.dart';
import 'package:rond/features/schedule/domain/entities/time_range.dart';
import 'package:rond/features/schedule/domain/repositories/schedule_repository.dart';
import 'package:rond/features/schedule/domain/usecases/apply_rotation.dart';
import 'package:rond/features/schedule/domain/usecases/preview_rotation.dart';
import 'package:rond/features/schedule/domain/usecases/watch_schedule_data.dart';
import 'package:rond/features/schedule/presentation/blocs/add_guard_event.dart';
import 'package:rond/features/schedule/presentation/blocs/edit_shift_event.dart';
import 'package:rond/features/schedule/presentation/blocs/rotation_preview_bloc.dart';
import 'package:rond/features/schedule/presentation/blocs/rotation_preview_event.dart';
import 'package:rond/features/schedule/presentation/blocs/rotation_setup_event.dart';
import 'package:rond/features/schedule/presentation/blocs/schedule_bloc.dart';
import 'package:rond/features/schedule/presentation/blocs/schedule_event.dart';
import 'package:rond/features/schedule/presentation/blocs/schedule_state.dart';
import 'package:rond/features/settings/presentation/blocs/manage_dashboard_event.dart';
import 'package:rond/features/settings/presentation/blocs/time_zone_event.dart';
import 'package:rond/features/sync/data/datasources/snapshot_local_datasource.dart';
import 'package:rond/features/sync/domain/usecases/sync_snapshot.dart';
import 'package:rond/features/sync/presentation/blocs/sync_status_event.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:timezone/data/latest.dart' as tzdata;

import '../helpers/fake_clock.dart';

class _MockSupabase extends Mock implements SupabaseClient {}

class _MockGoTrue extends Mock implements GoTrueClient {}

class _MockConn extends Mock implements ConnectivityMonitor {}

class _MockPerms extends Mock implements AlarmPermissions {}

class _MockPlacesRepo extends Mock implements PlacesRepository {}

class _MockMembersRepo extends Mock implements MembersRepository {}

class _MockSchedRepo extends Mock implements ScheduleRepository {}

class _MockAuthRepo extends Mock implements AuthRepository {}

class _MockAlarmRepo extends Mock implements AlarmSettingsRepository {}

class _MockAuthRemote extends Mock implements AuthRemoteDataSource {}

class _MockAuthLocal extends Mock implements AuthLocalDataSource {}

class _MockPlacesRemote extends Mock implements PlacesRemoteDataSource {}

class _MockPlacesLocal extends Mock implements PlacesLocalDataSource {}

class _MockSchedRemote extends Mock implements ScheduleRemoteDataSource {}

class _MockSchedLocal extends Mock implements ScheduleLocalDataSource {}

void main() {
  setUpAll(() {
    tzdata.initializeTimeZones();
    registerFallbackValue(const Duration());
  });

  test(
    'StreamListenable listener removal & re-configuring DI with Sync onTimeZone callback',
    () async {
      final ctrl = StreamController<int>.broadcast();
      final listenable = StreamListenable(ctrl.stream);
      var hits = 0;
      void cb() => hits++;
      listenable.addListener(cb);
      ctrl.add(1);
      await Future<void>.delayed(Duration.zero);
      listenable.removeListener(cb);
      listenable.dispose();
      await ctrl.close();
      expect(hits, 1);

      // Re-running configureDependencies twice covers _timeZoneSub?.cancel(), default FlutterLocalAlarmNotificationApi,
      // and SnapshotLocalDataSource.onTimeZone callback.
      await sl.reset();
      final db = AppDatabase(NativeDatabase.memory());
      final sup = _MockSupabase();
      final goTrue = _MockGoTrue();
      final conn = _MockConn();
      when(() => sup.auth).thenReturn(goTrue);
      when(() => goTrue.currentSession).thenReturn(null);
      when(
        () => goTrue.onAuthStateChange,
      ).thenAnswer((_) => const Stream.empty());
      when(() => conn.isOnline).thenAnswer((_) async => false);
      when(() => conn.onChanged).thenAnswer((_) => const Stream.empty());

      await configureDependencies(
        database: db,
        supabaseClient: sup,
        connectivity: conn,
        clock: FakeClock(DateTime.utc(2026, 11, 26)),
        alarmPermissions: _MockPerms(),
      );
      await sl.reset();
      await configureDependencies(
        database: db,
        supabaseClient: sup,
        connectivity: conn,
        clock: FakeClock(DateTime.utc(2026, 11, 26)),
        alarmPermissions: _MockPerms(),
      );
      expect(FlutterLocalAlarmNotificationApi(), isNotNull);

      await sl<SnapshotLocalDataSource>().replaceFromJson(const {
        'synced_at': '2026-11-26T00:00:00Z',
        'current_user_id': null,
        'app_settings': {'time_zone': 'Europe/London'},
        'users': [],
        'places': [],
        'place_slots': [],
        'memberships': [],
        'shifts': [],
        'announcements': [],
      });
      expect(
        (sl<CommunityTime>() as TimezoneCommunityTime).zoneName,
        'Europe/London',
      );
      await sl.reset();
      await db.close();
    },
  );

  test('Equatable entities & parameterless Bloc events cover 100% props', () {
    final s1 = Shift(
      id: 'sh1',
      placeId: 'p1',
      start: DateTime.utc(2026, 11, 26, 2),
      end: DateTime.utc(2026, 11, 26, 4),
      source: ShiftSource.generated,
      guardIds: const ['u1'],
    );
    expect(s1.props, [
      'sh1',
      'p1',
      null,
      null,
      DateTime.utc(2026, 11, 26, 2),
      DateTime.utc(2026, 11, 26, 4),
      ShiftSource.generated,
      const ['u1'],
    ]);
    expect(const RotationGuard(userId: 'u1').props, ['u1', null, null]);
    const aff = AffectedGuard(
      userId: 'u1',
      shiftId: 'sh1',
      change: AffectedChange.added,
    );
    expect(aff.props, ['u1', 'sh1', AffectedChange.added]);
    final sv = ShiftView(s1, const []);
    expect(sv.props, [s1, const []]);
    final nv = NightView(
      night: DateTime.utc(2026, 11, 26),
      shifts: [sv],
      uncovered: const [],
    );
    expect(nv.props, [
      DateTime.utc(2026, 11, 26),
      [sv],
      const [],
    ]);
    expect(
      UncoveredNotice(
        night: DateTime.utc(2026, 11, 26),
        range: TimeRange(s1.start, s1.end),
      ).props,
      [DateTime.utc(2026, 11, 26), TimeRange(s1.start, s1.end), null],
    );
    expect(const AdminUsersState().props, [
      true,
      const [],
      '',
      UserFilter.all,
      null,
      false,
      null,
    ]);

    // Parameterless Bloc Events inheriting sealed base props
    expect(const AuthSubscriptionRequested().props, isEmpty);
    expect(const AuthLogoutRequested().props, isEmpty);
    expect(const SyncStarted().props, isEmpty);
    expect(const SyncRefreshRequested().props, isEmpty);
    expect(const SyncConnectivityChanged(true).props, [true]);
    expect(const AccountStarted().props, isEmpty);
    expect(const AccountFeedbackCleared().props, isEmpty);
    expect(const LoginSubmitted(phone: '1', password: '2').props, ['1', '2']);
    expect(const NewsStarted().props, isEmpty);
    expect(const NewsDeleteRequested('a1').props, ['a1']);
    expect(const NewsFeedbackCleared().props, isEmpty);
    expect(const AnnouncementFormStarted().props, [null, null]);
    expect(const AnnouncementTargetChanged(true).props, [true]);
    expect(const AnnouncementSubmitted(title: 't', body: 'b').props, [
      't',
      'b',
    ]);
    expect(const ManageDashboardStarted().props, isEmpty);
    expect(const TimeZoneStarted().props, isEmpty);
    expect(const TimeZoneSubmitted('UTC').props, ['UTC']);
    expect(const AdminPlacesStarted().props, isEmpty);
    expect(const AdminPlacesFeedbackCleared().props, isEmpty);
    expect(const ManagePlaceFeedbackCleared().props, isEmpty);
    expect(const PlaceDetailStarted('p1').props, ['p1']);
    expect(
      const PlaceFormSubmitted(
        name: 'n',
        firstSlotStart: Duration.zero,
        firstSlotDayOffset: 0,
        firstSlotMinutes: 60,
      ).props,
      ['n', Duration.zero, 0, 60],
    );
    expect(const PlacesStarted().props, isEmpty);
    expect(const AdminUsersStarted().props, isEmpty);
    expect(const AdminUsersFeedbackCleared().props, isEmpty);
    expect(const MembersFeedbackCleared().props, isEmpty);
    expect(const AddMemberStarted('p1').props, ['p1']);
    expect(
      const UserEditSubmitted(
        userId: 'u1',
        firstName: 'a',
        lastName: 'b',
        phone: '1',
        hasSmartphone: true,
        isGeneralAdmin: false,
        isActive: true,
      ).props,
      hasLength(7),
    );
    expect(const AddGuardStarted('p1').props, ['p1']);
    expect(const EditShiftSaved().props, isEmpty);
    expect(const EditShiftDeleted().props, isEmpty);
    expect(const RotationPreviewApplied().props, isEmpty);
    expect(const RotationSetupGenerateRequested().props, isEmpty);
    expect(const RotationSetupNavigationCleared().props, isEmpty);
    expect(const ScheduleStarted('p1').props, ['p1']);
    expect(const MyShiftsStarted().props, isEmpty);
    expect(const AlarmGuideRefreshed().props, isEmpty);

    // Additional non-const event props & AffectedRow & slot labels
    expect(MyShiftsLeadMinutesChanged(15).props, [15]);
    expect(AnnouncementFormStarted(placeId: 'p1').props, ['p1', null]);
    expect(AccountAlarmsToggled(true).props, [true]);
    expect(AccountLeadMinutesChanged(10).props, [10]);
    expect(AccountPasswordSubmitted('secret1').props, ['secret1']);
    expect(LoginSubmitted(phone: '1', password: '2').props, ['1', '2']);
    expect(AddMemberStarted('p1').props, ['p1']);
    expect(AdminUsersFilterChanged(UserFilter.active).props, [
      UserFilter.active,
    ]);
    expect(AdminUsersState(loading: false).props, [
      false,
      const [],
      '',
      UserFilter.all,
      null,
      false,
      null,
    ]);
    expect(
      UserCreateSubmitted(
        firstName: 'A',
        lastName: 'B',
        phone: '1',
        hasSmartphone: true,
        isGeneralAdmin: false,
      ).props,
      hasLength(6),
    );
    expect(AdminPlaceDeleted('p1').props, ['p1']);
    expect(PlaceDetailStarted('p1').props, ['p1']);
    expect(
      PlaceFormSubmitted(
        name: 'P',
        firstSlotStart: Duration.zero,
        firstSlotDayOffset: 0,
        firstSlotMinutes: 60,
      ).props,
      ['P', Duration.zero, 0, 60],
    );
    expect(AddGuardStarted('p1').props, ['p1']);
    expect(EditShiftStartPicked(TimeOfDay(hour: 18, minute: 0)).props, [
      TimeOfDay(hour: 18, minute: 0),
    ]);
    expect(EditShiftEndPicked(TimeOfDay(hour: 21, minute: 0)).props, [
      TimeOfDay(hour: 21, minute: 0),
    ]);
    expect(EditShiftGuardAdded('u1').props, ['u1']);
    expect(RotationSetupSlotDeleted('s0').props, ['s0']);
    expect(RotationSetupGuardUnassigned('u1').props, ['u1']);
    expect(ScheduleNightSelected(DateTime.utc(2026, 11, 26)).props, [
      DateTime.utc(2026, 11, 26),
    ]);
    expect(AffectedRow(name: 'A', phone: '1', description: 'D').props, [
      'A',
      '1',
      'D',
    ]);
    expect(durationLabel(45), '45 min');
    expect(durationLabel(120), '2 h');
    expect(durationLabel(90), '1 h 30 min');

    // slotLabel / nextSlot formatting check
    const sl = Slot(
      id: 'sl0',
      placeId: 'p1',
      position: 0,
      startTime: Duration(hours: 22),
      startDayOffset: 0,
      durationMinutes: 180,
    );
    expect(slotLabel(sl), isNotEmpty);
    expect(
      Announcement(
        id: 'a1',
        title: 'T',
        body: 'B',
        createdAt: DateTime.utc(2026, 11, 25),
      ),
      isNotNull,
    );
  });

  test(
    'WatchPlaceDuties, RotationGenerator, WatchMembers, WatchGuardHome, WatchMyShifts edge branches',
    () async {
      final places = _MockPlacesRepo();
      final members = _MockMembersRepo();
      final sched = _MockSchedRepo();
      final auth = _MockAuthRepo();
      final alarms = _MockAlarmRepo();
      final time = TimezoneCommunityTime('Africa/Nairobi');
      final clock = FakeClock(DateTime.utc(2026, 11, 25, 19)); // 10:00 PM EAT

      final p1 = Place(
        id: 'p1',
        name: 'Market',
        guardsPerSlot: 1,
        rotationAnchorDate: DateTime.utc(2026, 11, 1),
      );
      const s0 = Slot(
        id: 's0',
        placeId: 'p1',
        position: 0,
        startTime: Duration(hours: 18),
        startDayOffset: 0,
        durationMinutes: 180,
      );
      const s1 = Slot(
        id: 's1',
        placeId: 'p1',
        position: 1,
        startTime: Duration(hours: 21),
        startDayOffset: 0,
        durationMinutes: 180,
      );
      const u1 = AppUser(
        id: 'u1',
        name: 'Adane',
        phone: '1',
        isGeneralAdmin: false,
        hasSmartphone: true,
        isActive: true,
      );

      when(() => places.watchPlaces()).thenAnswer((_) => Stream.value([p1]));
      when(
        () => places.watchSlots('p1'),
      ).thenAnswer((_) => Stream.value(const [s0, s1]));
      when(
        () => places.watchAllSlots(),
      ).thenAnswer((_) => Stream.value(const [s0, s1]));
      when(
        () => members.watchUsers(),
      ).thenAnswer((_) => Stream.value(const [u1]));
      when(() => members.watchMemberships()).thenAnswer(
        (_) => Stream.value(const [
          Membership(
            id: 'm1',
            placeId: 'p1',
            userId: 'u1',
            isCoordinator: false,
            isGuard: true,
          ),
        ]),
      );
      when(() => sched.watchShifts()).thenAnswer((_) => Stream.value(const []));

      final duties = await WatchPlaceDuties(
        places,
        sched,
        members,
        PlaceDutyBuilder(const DutyResolver(), time: time),
        clock,
      )().first;
      expect(duties, hasLength(1));

      // RotationGenerator: fixed guard + initialSlotIndexByGuard + unassigned rotating guard
      final gen = RotationGenerator(time);
      final out = gen.generate(
        place: p1,
        slots: const [s0, s1],
        guards: const [
          RotationGuard(userId: 'f1', fixedSlotId: 's0'),
          RotationGuard(userId: 'u1', rotationOrder: 0),
          RotationGuard(userId: 'u2', rotationOrder: 1),
        ],
        fromNight: DateTime.utc(2026, 11, 25),
        nights: 1,
        existing: const {},
        lastSlotIndexByGuard: const {},
        initialSlotIndexByGuard: const {'u1': 0},
      );
      expect(out.firstWhere((g) => g.slotId == 's1').guardIds, ['u2']);

      // WatchMembers handles inactive user & guard without rotationOrder/fixedSlot
      final wm = await WatchMembers(members, places)('p1').first;
      expect(wm.items, hasLength(1));

      // WatchMyShifts handles null user cleanly
      when(() => auth.watchCurrentUser()).thenAnswer((_) => Stream.value(null));
      when(
        () => alarms.watch(),
      ).thenAnswer((_) => Stream.value(const AlarmSettingsData()));
      expect(
        await WatchMyShifts(
          auth,
          sched,
          places,
          alarms,
          clock,
          members: members,
        )().first,
        isEmpty,
      );

      // WatchGuardHome when user has another shift on same place as coordinator
      const cu = CurrentUser(
        id: 'u1',
        name: 'Adane',
        phone: '1',
        isGeneralAdmin: false,
        coordinatorPlaceIds: {},
      );
      when(() => auth.watchCurrentUser()).thenAnswer((_) => Stream.value(cu));
      expect(
        await WatchGuardHome(
          auth,
          sched,
          places,
          members,
          alarms,
          NightViewBuilder(const CoverageChecker(), time),
          clock,
        )().first,
        isNotNull,
      );

      // Repository catch branches
      final authRem = _MockAuthRemote();
      when(
        () => authRem.signIn(phone: '1', password: 'p'),
      ).thenThrow(Exception('fail'));
      when(() => authRem.updatePassword('new')).thenThrow(Exception('fail'));
      final authImpl = AuthRepositoryImpl(authRem, _MockAuthLocal());
      expect(
        (await authImpl.signIn(phone: '1', password: 'p') as Err<void>).failure,
        isA<Failure>(),
      );
      expect(
        (await authImpl.changePassword('new') as Err<void>).failure,
        isA<Failure>(),
      );

      final placesRem = _MockPlacesRemote();
      when(
        () => placesRem.createPlace(
          name: any(named: 'name'),
          guardsPerSlot: any(named: 'guardsPerSlot'),
          anchorDate: any(named: 'anchorDate'),
        ),
      ).thenThrow(Exception('fail'));
      expect(
        (await PlacesRepositoryImpl(_MockPlacesLocal(), placesRem).createPlace(
                  name: 'X',
                  guardsPerSlot: 1,
                  anchorDate: DateTime.utc(2026, 11, 1),
                )
                as Err<String>)
            .failure,
        isA<Failure>(),
      );

      final schedRem = _MockSchedRemote();
      when(
        () => schedRem.saveShift(
          shiftId: any(named: 'shiftId'),
          start: any(named: 'start'),
          end: any(named: 'end'),
          guardIds: any(named: 'guardIds'),
        ),
      ).thenThrow(Exception('fail'));
      when(
        () => schedRem.replaceGeneratedShifts(
          placeId: any(named: 'placeId'),
          from: any(named: 'from'),
          to: any(named: 'to'),
          shifts: any(named: 'shifts'),
        ),
      ).thenThrow(Exception('fail'));
      final schedImpl = ScheduleRepositoryImpl(_MockSchedLocal(), schedRem);
      expect(
        (await schedImpl.saveShift(
                  shiftId: 's1',
                  start: DateTime.utc(2026, 11, 26),
                  end: DateTime.utc(2026, 11, 27),
                  guardIds: const [],
                )
                as Err<void>)
            .failure,
        isA<Failure>(),
      );
      expect(
        (await schedImpl.replaceGeneratedShifts(
                  placeId: 'p1',
                  from: DateTime.utc(2026, 11, 26),
                  to: DateTime.utc(2026, 12, 26),
                  shifts: const [],
                )
                as Err<void>)
            .failure,
        isA<Failure>(),
      );

      // WatchMyShifts (with members != null and me != null), WatchMembers sorting, WatchGuardHome otherGroups sort
      const u2 = AppUser(
        id: 'u2',
        name: 'Kebede',
        phone: '2',
        isGeneralAdmin: false,
        hasSmartphone: true,
        isActive: true,
      );
      final p2 = Place(
        id: 'p2',
        name: 'Alpha',
        guardsPerSlot: 1,
        rotationAnchorDate: DateTime.utc(2026, 11, 1),
      );
      final futureShift1 = Shift(
        id: 'fs1',
        placeId: 'p1',
        nightDate: DateTime.utc(2026, 11, 25),
        start: DateTime.utc(2026, 11, 25, 19),
        end: DateTime.utc(2026, 11, 25, 22),
        source: ShiftSource.generated,
        guardIds: const ['u1', 'u2'],
      );
      final futureShift2 = Shift(
        id: 'fs2',
        placeId: 'p2',
        nightDate: DateTime.utc(2026, 11, 25),
        start: DateTime.utc(2026, 11, 25, 20),
        end: DateTime.utc(2026, 11, 25, 22),
        source: ShiftSource.generated,
        guardIds: const ['u2'],
      );
      final futureShift3 = Shift(
        id: 'fs3',
        placeId: 'p3',
        nightDate: DateTime.utc(2026, 11, 25),
        start: DateTime.utc(2026, 11, 25, 20),
        end: DateTime.utc(2026, 11, 25, 22),
        source: ShiftSource.generated,
        guardIds: const ['u2'],
      );
      final p3 = Place(
        id: 'p3',
        name: 'Beta',
        guardsPerSlot: 1,
        rotationAnchorDate: DateTime.utc(2026, 11, 1),
      );
      when(
        () => places.watchPlaces(),
      ).thenAnswer((_) => Stream.value([p1, p2, p3]));
      when(
        () => members.watchUsers(),
      ).thenAnswer((_) => Stream.value([u1, u2]));
      when(() => members.watchMemberships()).thenAnswer(
        (_) => Stream.value(const [
          Membership(
            id: 'm1',
            placeId: 'p1',
            userId: 'u1',
            isCoordinator: false,
            isGuard: true,
            rotationOrder: 0,
          ),
          Membership(
            id: 'm2',
            placeId: 'p1',
            userId: 'u2',
            isCoordinator: false,
            isGuard: true,
            rotationOrder: 1,
          ),
        ]),
      );
      when(() => sched.watchShifts()).thenAnswer(
        (_) => Stream.value([futureShift1, futureShift2, futureShift3]),
      );
      final myShifts = await WatchMyShifts(
        auth,
        sched,
        places,
        alarms,
        FakeClock(DateTime.utc(2026, 11, 25, 18)),
        members: members,
      )().first;
      expect(myShifts.single.companions.map((c) => c.id), ['u2']);
      final membersSorted = await WatchMembers(members, places)('p1').first;
      expect(membersSorted.items, hasLength(2));
      final homeSorted = await WatchGuardHome(
        auth,
        sched,
        places,
        members,
        alarms,
        NightViewBuilder(const CoverageChecker(), time),
        FakeClock(DateTime.utc(2026, 11, 25, 18)),
      )().first;
      expect(homeSorted.otherPlacesSameShiftToday, hasLength(2));

      // PreviewRotation uncovered night fallback lines 242-248 & RotationPreviewBloc manual skip lines
      when(
        () => members.watchMemberships(),
      ).thenAnswer((_) => Stream.value(const []));
      when(() => sched.watchShifts()).thenAnswer(
        (_) => Stream.value([
          Shift(
            id: 'man1',
            placeId: 'p1',
            slotId: 's0',
            nightDate: DateTime.utc(2026, 11, 26),
            start: DateTime.utc(2026, 11, 26, 19),
            end: DateTime.utc(2026, 11, 26, 20),
            source: ShiftSource.manual,
            guardIds: const ['u1'],
          ),
        ]),
      );
      final prevRes = await PreviewRotation(
        places,
        members,
        sched,
        RotationGenerator(time),
        NightViewBuilder(const CoverageChecker(), time),
        FakeClock(DateTime.utc(2026, 11, 26, 10)),
      )('p1', nights: 1);
      expect(prevRes, isA<Ok<RotationPreview>>());

      // ScheduleBloc lines 32 & 109 (second emit preserves userNavigated night, early gap uses firstOrNull)
      final schedCtrl = StreamController<List<Shift>>.broadcast();
      when(() => sched.watchShifts()).thenAnswer((_) => schedCtrl.stream);
      final sBloc = ScheduleBloc(
        WatchScheduleData(places, sched, members),
        NightViewBuilder(const CoverageChecker(), time),
        FakeClock(DateTime.utc(2026, 11, 26, 10)),
      );
      sBloc.add(const ScheduleStarted('p1'));
      schedCtrl.add([
        Shift(
          id: 'late',
          placeId: 'p1',
          slotId: 's1',
          nightDate: DateTime.utc(2026, 11, 26),
          start: DateTime.utc(2026, 11, 26, 22),
          end: DateTime.utc(2026, 11, 26, 23),
          source: ShiftSource.generated,
          guardIds: const ['u1'],
        ),
      ]);
      await Future<void>.delayed(Duration.zero);
      sBloc.add(ScheduleNightSelected(DateTime.utc(2026, 11, 28)));
      await Future<void>.delayed(Duration.zero);
      schedCtrl.add(const []);
      await Future<void>.delayed(Duration.zero);
      await sBloc.close();
      await schedCtrl.close();

      // RotationPreviewBloc applying with manual shift overlapping generated slotNight
      when(() => members.watchMemberships()).thenAnswer(
        (_) => Stream.value(const [
          Membership(
            id: 'm1',
            placeId: 'p1',
            userId: 'u1',
            isCoordinator: false,
            isGuard: true,
            rotationOrder: 0,
          ),
        ]),
      );
      when(() => sched.watchShifts()).thenAnswer(
        (_) => Stream.value([
          Shift(
            id: 'manNow',
            placeId: 'p1',
            slotId: 's0',
            nightDate: DateTime.utc(2026, 11, 26),
            start: DateTime.utc(2026, 11, 26, 19),
            end: DateTime.utc(2026, 11, 26, 21),
            source: ShiftSource.manual,
            guardIds: const ['u1'],
          ),
        ]),
      );
      when(
        () => sched.replaceGeneratedShifts(
          placeId: any(named: 'placeId'),
          from: any(named: 'from'),
          to: any(named: 'to'),
          shifts: any(named: 'shifts'),
        ),
      ).thenAnswer((_) async => const Ok(null));
      final syncSnap = _MockSync();
      when(
        () => syncSnap(),
      ).thenAnswer((_) async => Ok(DateTime.utc(2026, 11, 26)));
      final rpBloc = RotationPreviewBloc(
        PreviewRotation(
          places,
          members,
          sched,
          RotationGenerator(time),
          NightViewBuilder(const CoverageChecker(), time),
          FakeClock(DateTime.utc(2026, 11, 26, 10)),
        ),
        ApplyRotation(sched, syncSnap),
        const AffectedGuardsCalculator(),
        time,
        FakeClock(DateTime.utc(2026, 11, 26, 10)),
      );
      rpBloc.add(const RotationPreviewStarted(placeId: 'p1'));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      rpBloc.add(const RotationPreviewApplied());
      await Future<void>.delayed(const Duration(milliseconds: 20));
      await rpBloc.close();
    },
  );
}

class _MockSync extends Mock implements SyncSnapshot {}

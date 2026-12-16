import 'package:go_router/go_router.dart';

import '../core/util/stream_listenable.dart';
import '../features/alarms/presentation/pages/alarm_guide_page.dart';
import '../features/alarms/presentation/pages/my_shifts_page.dart';
import '../features/alarms/presentation/pages/ringtone_page.dart';
import '../features/announcements/domain/entities/announcement.dart';
import '../features/announcements/presentation/pages/new_announcement_page.dart';
import '../features/announcements/presentation/pages/news_page.dart';
import '../features/auth/domain/entities/permissions.dart';
import '../features/auth/presentation/blocs/auth_bloc.dart';
import '../features/auth/presentation/blocs/auth_state.dart';
import '../features/auth/presentation/pages/account_page.dart';
import '../features/auth/presentation/pages/availability_page.dart';
import '../features/auth/presentation/pages/availability_saved_page.dart';
import '../features/auth/presentation/pages/change_password_page.dart';
import '../features/auth/presentation/pages/display_page.dart';
import '../features/auth/presentation/pages/login_page.dart';
import '../features/auth/presentation/pages/profile_page.dart';
import '../features/auth/presentation/pages/return_date_picker_page.dart';
import '../features/auth/presentation/pages/session_ended_page.dart';
import '../features/auth/presentation/pages/splash_page.dart';
import '../features/members/presentation/pages/add_member_page.dart';
import '../features/members/presentation/pages/add_user_page.dart';
import '../features/members/presentation/pages/admin_users_page.dart';
import '../features/members/presentation/pages/edit_user_page.dart';
import '../features/members/presentation/pages/members_page.dart';
import '../features/members/domain/entities/user_admin_item.dart';
import '../features/places/presentation/pages/add_place_page.dart';
import '../features/places/presentation/pages/manage_place_page.dart';
import '../features/places/presentation/pages/place_updates_page.dart';
import '../features/places/presentation/pages/places_page.dart';
import '../features/schedule/domain/entities/affected_guard.dart';
import '../features/schedule/presentation/pages/affected_guards_page.dart';
import '../features/schedule/presentation/pages/night_editor_page.dart';
import '../features/schedule/presentation/pages/rotation_preview_page.dart';
import '../features/schedule/presentation/pages/rotation_setup_page.dart';
import '../features/schedule/presentation/pages/schedule_page.dart';
import '../features/schedule/presentation/pages/tonight_timeline_page.dart';
import '../features/settings/presentation/pages/manage_page.dart';
import '../features/settings/presentation/pages/time_zone_page.dart';
import 'home_shell.dart';

/// Parses `/manage/place/:placeId/night?date=YYYY-MM-DD` as a UTC midnight
/// calendar date without shifting local midnight backward into the prior UTC day.
DateTime parseNightRouteDate(String? raw, [DateTime? fallback]) {
  if (raw != null) {
    final parsed = DateTime.tryParse(raw.trim());
    if (parsed != null) {
      return DateTime.utc(parsed.year, parsed.month, parsed.day);
    }
  }
  final base = fallback ?? DateTime.now();
  return DateTime.utc(base.year, base.month, base.day);
}

/// Optional calendar date param (`?date=YYYY-MM-DD`) when present in query.
DateTime? tryParseNightRouteDate(String? raw) {
  if (raw == null || raw.trim().isEmpty) return null;
  final parsed = DateTime.tryParse(raw.trim());
  if (parsed == null) return null;
  return DateTime.utc(parsed.year, parsed.month, parsed.day);
}

String placeScheduleRoute(String placeId, [DateTime? night]) {
  final base = '/manage/place/$placeId/schedule';
  if (night == null) return base;
  final y = night.year.toString().padLeft(4, '0');
  final m = night.month.toString().padLeft(2, '0');
  final d = night.day.toString().padLeft(2, '0');
  return '$base?date=$y-$m-$d';
}

/// Route guards centralize client UX navigation policy via [Permissions].
/// Server RLS enforces authorization.
GoRouter buildRouter(
  AuthBloc auth, [
  Permissions permissions = const Permissions(),
]) => GoRouter(
  initialLocation: auth.state is Authenticated
      ? permissions.landingRoute((auth.state as Authenticated).user)
      : '/places',
  refreshListenable: StreamListenable(auth.stream),
  redirect: (context, state) {
    final loc = state.matchedLocation;
    final s = auth.state;
    if (s is AuthUnknown) return loc == '/splash' ? null : '/splash';
    if (s is Unauthenticated) {
      if (s.sessionEnded) {
        return loc == '/session-ended' ? null : '/session-ended';
      }
      return loc == '/login' ? null : '/login';
    }
    final user = (s as Authenticated).user;

    if (loc == '/login' || loc == '/splash' || loc == '/session-ended') {
      return permissions.landingRoute(user);
    }
    if (loc.startsWith('/manage')) {
      if (!permissions.canAccessManageRoute(user)) {
        return '/places';
      }
      const placePrefix = '/manage/place/';
      if (loc.startsWith(placePrefix)) {
        final placeId = loc.substring(placePrefix.length).split('/').first;
        if (placeId.isNotEmpty && !permissions.canManagePlace(user, placeId)) {
          return permissions.landingRoute(user);
        }
      }
    }
    if ((loc.startsWith('/manage/users') &&
            !permissions.canManageUsers(user)) ||
        (loc.startsWith('/manage/places') &&
            !permissions.canManagePlaces(user)) ||
        (loc == '/manage/time-zone' && !permissions.canEditTimeZone(user))) {
      return permissions.landingRoute(user);
    }
    return null;
  },
  routes: [
    GoRoute(path: '/splash', builder: (_, _) => const SplashPage()),
    GoRoute(
      path: '/session-ended',
      builder: (_, _) => const SessionEndedPage(),
    ),
    GoRoute(path: '/login', builder: (_, _) => const LoginPage()),

    // ---- tabs
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) => HomeShell(shell: shell),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(path: '/places', builder: (_, _) => const PlacesPage()),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/my-shifts',
              builder: (_, _) => const MyShiftsPage(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: '/news', builder: (_, _) => const NewsPage())],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(path: '/manage', builder: (_, _) => const ManagePage()),
          ],
        ),
      ],
    ),

    // ---- full screen pages (pushed over tabs)
    GoRoute(path: '/account', builder: (_, _) => const AccountPage()),
    GoRoute(path: '/account/profile', builder: (_, _) => const ProfilePage()),
    GoRoute(path: '/account/display', builder: (_, _) => const DisplayPage()),
    GoRoute(
      path: '/account/password',
      builder: (_, _) => const ChangePasswordPage(),
    ),
    GoRoute(path: '/account/alarm', builder: (_, _) => const AlarmGuidePage()),
    GoRoute(
      path: '/account/alarm/ringtone',
      builder: (_, _) => const RingtonePage(),
    ),
    GoRoute(path: '/alarm-guide', builder: (_, _) => const AlarmGuidePage()),
    GoRoute(path: '/availability', builder: (_, _) => const AvailabilityPage()),
    GoRoute(
      path: '/availability/pick-date',
      builder: (_, s) =>
          ReturnDatePickerPage(initialDate: s.extra as DateTime?),
    ),
    GoRoute(
      path: '/availability/saved',
      builder: (_, s) =>
          AvailabilitySavedPage(args: s.extra as AvailabilitySavedArgs),
    ),
    GoRoute(
      path: '/affected',
      builder: (_, s) =>
          AffectedGuardsPage(rows: (s.extra as List<AffectedRow>?) ?? const []),
    ),
    GoRoute(
      path: '/announcement/new',
      builder: (_, _) => const NewAnnouncementPage(),
    ),
    GoRoute(
      path: '/announcement/edit',
      builder: (_, s) =>
          NewAnnouncementPage(existing: s.extra as Announcement?),
    ),

    // ---- place management
    GoRoute(
      path: '/manage/place/:placeId',
      builder: (_, s) => ManagePlacePage(placeId: s.pathParameters['placeId']!),
    ),
    GoRoute(
      path: '/manage/place/:placeId/schedule',
      builder: (_, s) => SchedulePage(
        placeId: s.pathParameters['placeId']!,
        initialNight: tryParseNightRouteDate(s.uri.queryParameters['date']),
      ),
    ),
    GoRoute(
      path: '/manage/place/:placeId/updates',
      builder: (_, s) => PlaceUpdatesPage(
        placeId: s.pathParameters['placeId']!,
        placeName: s.extra as String?,
      ),
    ),
    GoRoute(
      path: '/manage/place/:placeId/night',
      builder: (_, s) => NightEditorPage(
        placeId: s.pathParameters['placeId']!,
        night: parseNightRouteDate(s.uri.queryParameters['date']),
      ),
    ),
    GoRoute(
      path: '/manage/place/:placeId/members',
      builder: (_, s) => MembersPage(placeId: s.pathParameters['placeId']!),
    ),
    GoRoute(
      path: '/manage/place/:placeId/members/add',
      builder: (_, s) => AddMemberPage(placeId: s.pathParameters['placeId']!),
    ),
    GoRoute(
      path: '/manage/place/:placeId/rotation',
      builder: (_, s) =>
          RotationSetupPage(placeId: s.pathParameters['placeId']!),
    ),
    GoRoute(
      path: '/manage/place/:placeId/rotation/preview',
      builder: (_, s) => RotationPreviewPage(
        placeId: s.pathParameters['placeId']!,
        initialLineup: s.extra as Map<String, int>?,
      ),
    ),
    GoRoute(
      path: '/manage/place/:placeId/announcement',
      builder: (_, s) =>
          NewAnnouncementPage(placeId: s.pathParameters['placeId']!),
    ),

    // ---- general admin & cross-place routes
    GoRoute(
      path: '/manage/tonight',
      builder: (_, _) => const TonightTimelinePage(),
    ),
    GoRoute(
      path: '/manage/places/add',
      builder: (_, _) => const AddPlacePage(),
    ),
    GoRoute(path: '/manage/users', builder: (_, _) => const AdminUsersPage()),
    GoRoute(path: '/manage/users/add', builder: (_, _) => const AddUserPage()),
    GoRoute(
      path: '/manage/users/:userId/edit',
      builder: (_, s) => EditUserPage(item: s.extra as UserAdminItem),
    ),
    GoRoute(path: '/manage/time-zone', builder: (_, _) => const TimeZonePage()),
  ],
);

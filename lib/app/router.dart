import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/util/stream_listenable.dart';
import '../core/widgets/placeholder_page.dart';
import '../features/auth/presentation/auth_cubit.dart';
import '../features/auth/presentation/login_page.dart';
import '../features/places/presentation/place_detail_page.dart';
import '../features/places/presentation/places_page.dart';
import 'home_shell.dart';

/// Route guards only decide what is shown. The server decides what is allowed.
GoRouter buildRouter(AuthCubit auth) => GoRouter(
  initialLocation: '/places',
  refreshListenable: StreamListenable(auth.stream),
  redirect: (context, state) {
    final loc = state.matchedLocation;
    final s = auth.state;
    if (s is AuthUnknown) return loc == '/splash' ? null : '/splash';
    if (s is Unauthenticated) return loc == '/login' ? null : '/login';
    if (loc == '/login' || loc == '/splash') return '/places';
    return null;
  },
  routes: [
    GoRoute(
      path: '/splash',
      builder: (_, _) =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
    ),
    GoRoute(path: '/login', builder: (_, _) => const LoginPage()),
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) => HomeShell(shell: shell),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/places',
              builder: (_, _) => const PlacesPage(),
              routes: [
                GoRoute(
                  path: ':id',
                  builder: (_, s) =>
                      PlaceDetailPage(placeId: s.pathParameters['id']!),
                ),
              ],
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/my-shifts',
              builder: (_, _) => const PlaceholderPage('My shifts'),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/news',
              builder: (_, _) => const PlaceholderPage('Announcements'),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/manage',
              builder: (_, _) => const PlaceholderPage('Manage'),
              routes: [
                // TODO: replace placeholders as features are built (see docs/design).
                for (final p in [
                  'schedule',
                  'members',
                  'rotation',
                  'announcement',
                  'places',
                  'users',
                  'time-zone',
                  'account',
                  'alarm-guide',
                ])
                  GoRoute(path: p, builder: (_, _) => PlaceholderPage(p)),
              ],
            ),
          ],
        ),
      ],
    ),
  ],
);

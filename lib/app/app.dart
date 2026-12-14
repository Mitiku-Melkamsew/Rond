import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/l10n/app_strings.dart';
import '../core/theme/app_theme.dart';
import '../core/theme/app_theme_preference.dart';
import '../core/time/community_time.dart';
import '../features/alarms/domain/usecases/watch_alarm_settings.dart';
import '../features/auth/domain/entities/permissions.dart';
import '../features/auth/presentation/blocs/auth_bloc.dart';
import '../features/sync/presentation/blocs/sync_status_bloc.dart';
import 'injection.dart';
import 'router.dart';

class RondApp extends StatefulWidget {
  const RondApp({super.key});

  @override
  State<RondApp> createState() => _RondAppState();
}

class _RondAppState extends State<RondApp> {
  late final _router = buildRouter(sl<AuthBloc>(), sl<Permissions>());

  /// Only the theme choice matters here, so other alarm-setting writes must not
  /// rebuild MaterialApp (and with it every themed widget).
  late final Stream<AppThemePreference> _preference = sl<WatchAlarmSettings>()()
      .map((s) => s.themeMode)
      .distinct();

  /// Building a ThemeData is expensive; build each once.
  late final ThemeData _lightTheme = buildAppTheme(
    brightness: Brightness.light,
  );
  late final ThemeData _darkTheme = buildAppTheme(brightness: Brightness.dark);

  ThemeMode _themeMode(AppThemePreference preference) => switch (preference) {
    AppThemePreference.system => ThemeMode.system,
    AppThemePreference.light => ThemeMode.light,
    AppThemePreference.dark => ThemeMode.dark,
  };

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider<AuthBloc>.value(value: sl<AuthBloc>()),
      BlocProvider<SyncStatusBloc>.value(value: sl<SyncStatusBloc>()),
    ],
    child: RepositoryProvider<CommunityTime>.value(
      value: sl<CommunityTime>(),
      child: StreamBuilder<AppThemePreference>(
        stream: _preference,
        builder: (context, snapshot) {
          final preference = snapshot.data ?? AppThemePreference.system;
          return MaterialApp.router(
            title: AppStrings.appName,
            debugShowCheckedModeBanner: false,
            theme: _lightTheme,
            darkTheme: _darkTheme,
            themeMode: _themeMode(preference),
            routerConfig: _router,
          );
        },
      ),
    ),
  );
}

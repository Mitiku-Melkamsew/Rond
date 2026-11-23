import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/l10n/app_strings.dart';
import '../core/theme/app_theme.dart';
import '../core/time/community_time.dart';
import '../features/auth/presentation/auth_cubit.dart';
import '../features/sync/presentation/sync_status_cubit.dart';
import 'injection.dart';
import 'router.dart';

class RondApp extends StatefulWidget {
  const RondApp({super.key});
  @override
  State<RondApp> createState() => _RondAppState();
}

class _RondAppState extends State<RondApp> {
  late final _router = buildRouter(sl<AuthCubit>());

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider<AuthCubit>.value(value: sl<AuthCubit>()),
      BlocProvider<SyncStatusCubit>.value(value: sl<SyncStatusCubit>()),
    ],
    child: RepositoryProvider<CommunityTime>.value(
      value: sl<CommunityTime>(),
      child: MaterialApp.router(
        title: AppStrings.appName,
        theme: buildDarkTheme(),
        darkTheme: buildDarkTheme(),
        themeMode: ThemeMode.dark,
        routerConfig: _router,
      ),
    ),
  );
}

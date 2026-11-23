import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../core/l10n/app_strings.dart';
import '../features/sync/presentation/sync_status_cubit.dart';

/// Bottom navigation. TODO: hide the Manage tab for guards who are not coordinators or admins
/// (use Permissions + AuthCubit; the server still enforces).
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.shell});
  final StatefulNavigationShell shell;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  @override
  void initState() {
    super.initState();
    context.read<SyncStatusCubit>().refresh(); // SYN-2: sync on app start
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: widget.shell,
    bottomNavigationBar: NavigationBar(
      selectedIndex: widget.shell.currentIndex,
      onDestinationSelected: (i) => widget.shell.goBranch(
        i,
        initialLocation: i == widget.shell.currentIndex,
      ),
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home),
          label: AppStrings.places,
        ),
        NavigationDestination(
          icon: Icon(Icons.calendar_today_outlined),
          selectedIcon: Icon(Icons.calendar_today),
          label: AppStrings.myShifts,
        ),
        NavigationDestination(
          icon: Icon(Icons.notifications_outlined),
          selectedIcon: Icon(Icons.notifications),
          label: AppStrings.news,
        ),
        NavigationDestination(
          icon: Icon(Icons.settings_outlined),
          selectedIcon: Icon(Icons.settings),
          label: AppStrings.manage,
        ),
      ],
    ),
  );
}

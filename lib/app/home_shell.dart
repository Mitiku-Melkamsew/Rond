import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../core/l10n/app_strings.dart';
import '../core/theme/app_colors.dart';
import '../features/auth/domain/entities/permissions.dart';
import '../features/auth/presentation/blocs/auth_bloc.dart';
import '../features/auth/presentation/blocs/auth_state.dart';
import '../features/sync/presentation/blocs/sync_status_bloc.dart';
import '../features/sync/presentation/blocs/sync_status_event.dart';
import '../features/sync/presentation/widgets/sync_status_bar.dart';
import 'injection.dart';

/// Bottom navigation. Delegates tab visibility to [Permissions].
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
    context.read<SyncStatusBloc>().add(const SyncRefreshRequested());
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthBloc>().state;
    final perms = sl<Permissions>();
    final canManage = auth is Authenticated && perms.canSeeManageTab(auth.user);
    final idx = widget.shell.currentIndex;
    final selected = (!canManage && idx > 2) ? 0 : idx;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const SyncStatusBar(),
            Expanded(
              child: MediaQuery.removePadding(
                context: context,
                removeTop: true,
                child: widget.shell,
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: context.colors.outline)),
        ),
        child: NavigationBar(
          selectedIndex: selected,
          onDestinationSelected: (i) => widget.shell.goBranch(
            i,
            initialLocation: i == widget.shell.currentIndex,
          ),
          destinations: [
            const NavigationDestination(
              icon: Icon(Icons.nightlight_outlined),
              selectedIcon: Icon(Icons.nightlight),
              label: AppStrings.tonight,
            ),
            const NavigationDestination(
              icon: Icon(Icons.calendar_today_outlined),
              selectedIcon: Icon(Icons.calendar_today),
              label: AppStrings.myShifts,
            ),
            const NavigationDestination(
              icon: Icon(Icons.notifications_outlined),
              selectedIcon: Icon(Icons.notifications),
              label: AppStrings.news,
            ),
            if (canManage)
              const NavigationDestination(
                icon: Icon(Icons.admin_panel_settings_outlined),
                selectedIcon: Icon(Icons.admin_panel_settings),
                label: AppStrings.manage,
              ),
          ],
        ),
      ),
    );
  }
}

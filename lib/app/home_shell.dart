import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../core/l10n/app_strings.dart';
import '../core/theme/app_colors.dart';
import '../features/auth/domain/entities/permissions.dart';
import '../features/auth/presentation/blocs/auth_bloc.dart';
import '../features/auth/presentation/blocs/auth_state.dart';
import '../features/settings/presentation/blocs/manage_dashboard_bloc.dart';
import '../features/settings/presentation/blocs/manage_dashboard_event.dart';
import '../features/settings/presentation/blocs/manage_dashboard_state.dart';
import '../features/sync/domain/entities/shift_change.dart';
import '../features/sync/domain/repositories/sync_repository.dart';
import '../features/sync/presentation/blocs/sync_status_bloc.dart';
import '../features/sync/presentation/blocs/sync_status_event.dart';
import 'injection.dart';

/// Bottom navigation. Delegates tab visibility to [Permissions].
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.shell});
  final StatefulNavigationShell shell;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  /// Created once. Creating it inside build() re-subscribed to the database on
  /// every rebuild of the shell.
  late final Stream<List<ShiftChange>> _changes =
      sl.isRegistered<SyncRepository>()
      ? sl<SyncRepository>().watchShiftChanges()
      : Stream.value(const <ShiftChange>[]);

  @override
  void initState() {
    super.initState();
    context.read<SyncStatusBloc>().add(const SyncRefreshRequested());
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthBloc>().state;
    final perms = sl<Permissions>();
    final user = auth is Authenticated ? auth.user : null;
    final canManage = user != null && perms.canSeeManageTab(user);
    final idx = widget.shell.currentIndex;
    final selected = (!canManage && idx > 2) ? 0 : idx;

    Widget buildNav(int gapCount, bool hasShiftChanges, bool hasPlaceUpdates) {
      Widget manageIcon(IconData icon) {
        if (gapCount > 0) {
          return Badge.count(count: gapCount, child: Icon(icon));
        }
        if (hasPlaceUpdates) {
          return Badge(
            smallSize: 8,
            backgroundColor: context.colors.danger,
            child: Icon(icon),
          );
        }
        return Icon(icon);
      }

      Widget shiftsIcon(IconData icon) => hasShiftChanges
          ? Badge(
              smallSize: 8,
              backgroundColor: context.colors.danger,
              child: Icon(icon),
            )
          : Icon(icon);
      return DecoratedBox(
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
            NavigationDestination(
              icon: shiftsIcon(Icons.calendar_today_outlined),
              selectedIcon: shiftsIcon(Icons.calendar_today),
              label: AppStrings.myShifts,
            ),
            const NavigationDestination(
              icon: Icon(Icons.notifications_outlined),
              selectedIcon: Icon(Icons.notifications),
              label: AppStrings.news,
            ),
            if (canManage)
              NavigationDestination(
                icon: manageIcon(Icons.admin_panel_settings_outlined),
                selectedIcon: manageIcon(Icons.admin_panel_settings),
                label: AppStrings.manage,
              ),
          ],
        ),
      );
    }

    return StreamBuilder<List<ShiftChange>>(
      stream: _changes,
      builder: (context, changeSnap) {
        final changes = changeSnap.data ?? const <ShiftChange>[];
        final hasShiftChanges = changes.any((c) => !c.seen && c.forMe);
        final hasPlaceUpdates = changes.any((c) => !c.seen && !c.forMe);
        return Scaffold(
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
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
          bottomNavigationBar:
              canManage && sl.isRegistered<ManageDashboardBloc>()
              ? BlocProvider(
                  create: (_) =>
                      sl<ManageDashboardBloc>()
                        ..add(const ManageDashboardStarted()),
                  child: BlocBuilder<ManageDashboardBloc, ManageDashboardState>(
                    builder: (_, s) {
                      final gaps = s.items
                          .where((i) => user.canManagePlace(i.place.id))
                          .fold<int>(0, (sum, i) => sum + i.uncoveredCount);
                      return buildNav(gaps, hasShiftChanges, hasPlaceUpdates);
                    },
                  ),
                )
              : buildNav(0, hasShiftChanges, hasPlaceUpdates),
        );
      },
    );
  }
}

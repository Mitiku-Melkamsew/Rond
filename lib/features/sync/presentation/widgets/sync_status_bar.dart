import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/time/community_time.dart';
import '../../../../core/time/community_time_format.dart';
import '../../../../core/widgets/info_banner.dart';
import '../blocs/sync_status_bloc.dart';
import '../blocs/sync_status_event.dart';
import '../blocs/sync_status_state.dart';

/// One shell-level truth for sync state. Shows only when something needs
/// attention, so it never competes with the page content.
class SyncStatusBar extends StatelessWidget {
  const SyncStatusBar({super.key});

  @override
  Widget build(BuildContext context) => BlocBuilder<SyncStatusBloc, SyncStatus>(
    builder: (context, s) {
      if (s.isOnline && !s.isSyncing && s.failure == null) {
        return const SizedBox.shrink();
      }
      final time = context.read<CommunityTime>();
      final freshness = s.lastSyncedAt == null
          ? 'no saved data yet'
          : 'showing data from ${time.clock(s.lastSyncedAt!)}';
      void retry() =>
          context.read<SyncStatusBloc>().add(const SyncRefreshRequested());

      final Widget banner;
      if (!s.isOnline) {
        banner = InfoBanner(
          'Offline · $freshness',
          tone: Tone.warning,
          icon: Icons.cloud_off_outlined,
          trailing: TextButton(onPressed: retry, child: const Text('Retry')),
        );
      } else if (s.failure != null) {
        banner = InfoBanner(
          "Couldn't refresh · $freshness",
          tone: Tone.danger,
          icon: Icons.sync_problem_outlined,
          trailing: TextButton(onPressed: retry, child: const Text('Retry')),
        );
      } else {
        banner = const InfoBanner(
          'Syncing…',
          tone: Tone.accent,
          icon: Icons.sync,
        );
      }

      return Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSizes.pagePadding,
          AppSpacing.xs,
          AppSizes.pagePadding,
          0,
        ),
        child: banner,
      );
    },
  );
}

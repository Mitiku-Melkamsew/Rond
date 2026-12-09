import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/l10n/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/time/community_time.dart';
import '../../../../core/time/community_time_format.dart';
import '../blocs/sync_status_bloc.dart';
import '../blocs/sync_status_event.dart';
import '../blocs/sync_status_state.dart';

/// Compact sync status for the home page. Tap to sync now.
class SyncChip extends StatelessWidget {
  const SyncChip({super.key});

  @override
  Widget build(BuildContext context) {
    final time = context.read<CommunityTime>();
    return BlocBuilder<SyncStatusBloc, SyncStatus>(
      builder: (context, s) {
        void refresh() =>
            context.read<SyncStatusBloc>().add(const SyncRefreshRequested());

        final IconData icon;
        final Tone tone;
        if (!s.isOnline) {
          icon = Icons.cloud_off_outlined;
          tone = Tone.warning;
        } else if (s.isSyncing) {
          icon = Icons.sync;
          tone = Tone.primary;
        } else if (s.failure != null) {
          icon = Icons.sync_problem_outlined;
          tone = Tone.danger;
        } else {
          icon = Icons.cloud_done_outlined;
          tone = Tone.success;
        }
        final lastSync = s.lastSyncedAt == null
            ? 'Not synced yet'
            : time.clock(s.lastSyncedAt!);
        final lastSyncDescription = s.lastSyncedAt == null
            ? lastSync
            : 'Last synced $lastSync';
        final status = !s.isOnline
            ? AppStrings.offline
            : s.isSyncing
            ? AppStrings.syncing
            : s.failure != null
            ? 'Sync failed'
            : 'Synced';

        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: '$status · $lastSyncDescription',
              visualDensity: VisualDensity.compact,
              onPressed: refresh,
              icon: Icon(icon, color: context.colors.tone(tone)),
            ),
            if (!s.isOnline)
              Padding(
                padding: const EdgeInsets.only(right: AppSpacing.xs),
                child: Text(
                  lastSync,
                  style: context.text.bodySmall?.copyWith(
                    color: context.colors.muted,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

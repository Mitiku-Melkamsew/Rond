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

/// SYN-4: always shows offline state or last synced time cleanly in headers. Tap to sync now.
class SyncChip extends StatelessWidget {
  const SyncChip({super.key});

  @override
  Widget build(BuildContext context) {
    final time = context.read<CommunityTime>();
    return BlocBuilder<SyncStatusBloc, SyncStatus>(
      builder: (context, s) {
        void refresh() =>
            context.read<SyncStatusBloc>().add(const SyncRefreshRequested());

        if (s.isOnline &&
            !s.isSyncing &&
            s.failure == null &&
            s.lastSyncedAt != null) {
          return InkWell(
            onTap: refresh,
            borderRadius: BorderRadius.circular(AppRadius.sm),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xs,
                vertical: AppSpacing.xs,
              ),
              child: Text(
                'Updated ${time.clock(s.lastSyncedAt!)}',
                style: context.text.bodyMedium?.copyWith(
                  color: context.colors.muted,
                ),
              ),
            ),
          );
        }

        final String label;
        final Tone tone;
        if (!s.isOnline) {
          label = AppStrings.offline;
          tone = Tone.warning;
        } else if (s.isSyncing) {
          label = AppStrings.syncing;
          tone = Tone.accent;
        } else if (s.failure != null) {
          label = 'Sync failed';
          tone = Tone.danger;
        } else {
          label = 'Tap to sync';
          tone = Tone.neutral;
        }
        final c = context.colors;
        return InkWell(
          onTap: refresh,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.xs,
            ),
            decoration: BoxDecoration(
              color: c.container(tone),
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
            child: Text(
              label,
              style: context.text.bodySmall?.copyWith(
                color: c.tone(tone),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        );
      },
    );
  }
}

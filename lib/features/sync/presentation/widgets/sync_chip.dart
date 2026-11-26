import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/l10n/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/time/community_time.dart';
import '../../../../core/time/community_time_format.dart';
import '../blocs/sync_status_bloc.dart';
import '../blocs/sync_status_event.dart';
import '../blocs/sync_status_state.dart';

/// SYN-4: always shows offline state and the last synced time. Tap to sync now.
class SyncChip extends StatelessWidget {
  const SyncChip({super.key});

  @override
  Widget build(BuildContext context) {
    final time = context.read<CommunityTime>();
    return BlocBuilder<SyncStatusBloc, SyncStatus>(
      builder: (context, s) {
        final String label;
        final Tone tone;
        if (!s.isOnline) {
          label = AppStrings.offline;
          tone = Tone.warning;
        } else if (s.isSyncing) {
          label = AppStrings.syncing;
          tone = Tone.warning;
        } else if (s.failure != null) {
          label = 'Sync failed';
          tone = Tone.danger;
        } else if (s.lastSyncedAt != null) {
          label = 'Synced ${time.clock(s.lastSyncedAt!)}';
          tone = Tone.success;
        } else {
          label = 'Not synced';
          tone = Tone.neutral;
        }
        final color = context.colors.tone(tone);
        return ActionChip(
          label: Text(
            label,
            style: context.text.bodySmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
          side: BorderSide(color: color),
          backgroundColor: Colors.transparent,
          onPressed: () =>
              context.read<SyncStatusBloc>().add(const SyncRefreshRequested()),
        );
      },
    );
  }
}

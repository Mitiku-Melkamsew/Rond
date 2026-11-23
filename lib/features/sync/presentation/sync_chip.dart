import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/time/community_time.dart';
import '../../../core/time/time_formatter.dart';
import 'sync_status_cubit.dart';

/// SYN-4: always shows offline state and the last synced time. Tap to sync now.
class SyncChip extends StatelessWidget {
  const SyncChip({super.key});

  @override
  Widget build(BuildContext context) {
    final time = context.read<CommunityTime>();
    return BlocBuilder<SyncStatusCubit, SyncStatus>(
      builder: (context, s) {
        final String label;
        final Color color;
        if (!s.isOnline) {
          label = AppStrings.offline;
          color = AppColors.amber;
        } else if (s.isSyncing) {
          label = AppStrings.syncing;
          color = AppColors.amber;
        } else if (s.failure != null) {
          label = 'Sync failed';
          color = AppColors.bad;
        } else if (s.lastSyncedAt != null) {
          label = 'Synced ${TimeFormatter.time(time.toLocal(s.lastSyncedAt!))}';
          color = AppColors.ok;
        } else {
          label = 'Not synced';
          color = AppColors.muted;
        }
        return ActionChip(
          label: Text(
            label,
            style: TextStyle(color: color, fontWeight: FontWeight.w600),
          ),
          side: BorderSide(color: color),
          backgroundColor: Colors.transparent,
          onPressed: () => context.read<SyncStatusCubit>().refresh(),
        );
      },
    );
  }
}

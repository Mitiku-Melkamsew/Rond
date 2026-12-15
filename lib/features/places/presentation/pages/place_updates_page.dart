import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/time/community_time.dart';
import '../../../../core/time/community_time_format.dart';
import '../../../../core/time/time_formatter.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/gap.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../../sync/domain/entities/shift_change.dart';
import '../../../sync/domain/repositories/sync_repository.dart';

/// UPD-1: schedule changes for one place, shown to its coordinators and GAs.
class PlaceUpdatesPage extends StatelessWidget {
  const PlaceUpdatesPage({super.key, required this.placeId, this.placeName});

  final String placeId;
  final String? placeName;

  @override
  Widget build(BuildContext context) {
    final repo = sl<SyncRepository>();
    return StreamBuilder<List<ShiftChange>>(
      stream: repo.watchShiftChanges(),
      builder: (context, snap) {
        final changes = [
          for (final c in snap.data ?? const <ShiftChange>[])
            if (c.placeId == placeId && !c.forMe) c,
        ];
        final unseen = changes.where((c) => !c.seen).length;
        final time = context.read<CommunityTime>();
        return AppPage(
          title: 'Updates',
          headingSubtitle: placeName ?? 'Place',
          children: [
            if (changes.isEmpty)
              const SizedBox(
                height: 320,
                child: EmptyState(
                  icon: Icons.notifications_none_outlined,
                  title: 'No updates yet',
                  message: 'Changes to this place’s schedule will appear here.',
                ),
              )
            else ...[
              Text(
                unseen == 0
                    ? 'You are up to date.'
                    : '$unseen new ${unseen == 1 ? 'change' : 'changes'} since you last checked.',
                style: context.text.bodyMedium?.copyWith(
                  color: context.colors.muted,
                ),
              ),
              if (unseen > 0)
                OutlinedButton.icon(
                  onPressed: () =>
                      repo.markShiftChangesSeen(placeId: placeId, forMe: false),
                  icon: const Icon(Icons.done_all),
                  label: const Text('Mark all as seen'),
                ),
              for (final change in changes)
                _UpdateCard(change: change, time: time),
            ],
          ],
        );
      },
    );
  }
}

class _UpdateCard extends StatelessWidget {
  const _UpdateCard({required this.change, required this.time});

  final ShiftChange change;
  final CommunityTime time;

  @override
  Widget build(BuildContext context) {
    final (icon, label) = switch (change.kind) {
      ShiftChangeKind.added => (Icons.add_circle_outline, 'Shift added'),
      ShiftChangeKind.removed => (Icons.remove_circle_outline, 'Shift removed'),
      ShiftChangeKind.changed => (Icons.edit_outlined, 'Shift changed'),
    };
    final detail = switch (change.kind) {
      ShiftChangeKind.removed => _range(
        time,
        change.oldStart,
        change.oldEnd,
        prefix: 'Was ',
      ),
      ShiftChangeKind.added => _range(
        time,
        change.newStart,
        change.newEnd,
        prefix: 'Now ',
      ),
      ShiftChangeKind.changed =>
        '${_range(time, change.oldStart, change.oldEnd, prefix: 'Was ')}\n'
            '${_range(time, change.newStart, change.newEnd, prefix: 'Now ')}',
    };
    return AppCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: context.colors.primary),
          Gap.sm,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(label, style: context.text.titleMedium),
                    ),
                    if (!change.seen)
                      const StatusChip('New', tone: Tone.primary),
                  ],
                ),
                Gap.xs,
                Text(
                  detail,
                  style: context.text.bodyMedium?.copyWith(
                    color: context.colors.muted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _range(
    CommunityTime time,
    DateTime? start,
    DateTime? end, {
    String prefix = '',
  }) {
    if (start == null || end == null) return '$prefix—';
    final localStart = time.toLocal(start);
    final localEnd = time.toLocal(end);
    return '$prefix${time.day(start)} · '
        '${TimeFormatter.range(localStart, localEnd)}';
  }
}

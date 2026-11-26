import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/time/community_time.dart';
import '../../../../core/time/community_time_format.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/guard_tile.dart';
import '../../../../core/widgets/info_banner.dart';
import '../../../../core/widgets/section_label.dart';
import '../../../../core/widgets/skeleton_card.dart';
import '../../../sync/presentation/widgets/online_builder.dart';
import '../../domain/entities/shift.dart';
import '../blocs/edit_shift_bloc.dart';
import '../blocs/edit_shift_event.dart';
import '../blocs/edit_shift_state.dart';

/// SHF-2, SHF-4, SHF-8, SHF-9: change this night's times and guards.
class EditShiftPage extends StatelessWidget {
  const EditShiftPage({
    super.key,
    required this.placeId,
    required this.shiftId,
  });

  final String placeId;
  final String shiftId;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<EditShiftBloc>()..add(EditShiftStarted(shiftId)),
    child: _View(placeId: placeId),
  );
}

class _View extends StatelessWidget {
  const _View({required this.placeId});
  final String placeId;

  Future<void> _pickTime(
    BuildContext context,
    DateTime utc,
    void Function(TimeOfDay) onPicked,
  ) async {
    final l = context.read<CommunityTime>().toLocal(utc);
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: l.hour, minute: l.minute),
    );
    if (t != null) onPicked(t);
  }

  @override
  Widget build(BuildContext context) {
    final time = context.read<CommunityTime>();
    return BlocConsumer<EditShiftBloc, EditShiftState>(
      listenWhen: (a, b) => a.affected == null && b.affected != null,
      listener: (context, s) {
        if (s.affected!.isEmpty) {
          context.pop();
        } else {
          context.pushReplacement('/affected', extra: s.affected);
        }
      },
      builder: (context, s) {
        final bloc = context.read<EditShiftBloc>();
        if (s.loading) {
          return const AppPage(title: 'Edit shift', children: [SkeletonList()]);
        }
        final shift = s.data?.shift;
        if (shift == null || s.start == null) {
          return const AppPage(
            title: 'Edit shift',
            children: [Text('Shift not found')],
          );
        }
        final users = {for (final u in s.data!.users) u.id: u};
        String? homePlace(String userId) {
          final mine = s.data!.memberships
              .where((m) => m.userId == userId)
              .toList();
          if (mine.isEmpty || mine.any((m) => m.placeId == placeId)) {
            return null;
          }
          final guardHome =
              mine.where((m) => m.isGuard).firstOrNull ?? mine.first;
          return s.data!.placeNames[guardHome.placeId];
        }

        return AppPage(
          title: 'Edit shift',
          bottom: s.readOnly
              ? null
              : OnlineBuilder(
                  builder: (_, online) => FilledButton(
                    onPressed: s.saving || !online
                        ? null
                        : () => bloc.add(const EditShiftSaved()),
                    child: s.saving
                        ? const SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Save'),
                  ),
                ),
          children: [
            Text(
              '${time.day(s.start!)} · changes this night only',
              style: context.text.bodyMedium?.copyWith(
                color: context.colors.muted,
              ),
            ),
            if (s.readOnly)
              const InfoBanner(
                'This shift has already ended and is read-only.',
                tone: Tone.neutral,
                icon: Icons.lock_outline,
              ),
            if (!s.readOnly) const OfflineBanner(),
            if (s.error != null) InfoBanner(s.error!, tone: Tone.danger),
            for (final e in s.conflicts.entries)
              for (final other in e.value.take(1))
                InfoBanner(
                  '${users[e.key]?.displayName ?? 'This guard'} is also on duty at ${s.data!.placeNames[other.placeId] ?? 'another place'}, '
                  '${time.range(other.start, other.end)} that night. You can still save.',
                ),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: s.readOnly
                        ? null
                        : () => _pickTime(
                            context,
                            s.start!,
                            (t) => bloc.add(EditShiftStartPicked(t)),
                          ),
                    child: Text(
                      'Start ${time.day(s.start!)} ${time.clock(s.start!)}',
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton(
                    onPressed: s.readOnly
                        ? null
                        : () => _pickTime(
                            context,
                            s.end!,
                            (t) => bloc.add(EditShiftEndPicked(t)),
                          ),
                    child: Text(
                      'End ${time.day(s.end!)} ${time.clock(s.end!)}',
                    ),
                  ),
                ),
              ],
            ),
            const SectionLabel('Guards'),
            AppCard(
              child: s.guardIds.isEmpty
                  ? Text(
                      'No guard assigned',
                      style: context.text.bodyMedium?.copyWith(
                        color: context.colors.danger,
                      ),
                    )
                  : Column(
                      children: [
                        for (final id in s.guardIds)
                          if (users[id] != null)
                            GuardTile(
                              name: users[id]!.displayName,
                              phone: users[id]!.phone,
                              dormant: !users[id]!.isActive,
                              badge: homePlace(id) == null
                                  ? null
                                  : 'from ${homePlace(id)}',
                              trailing: s.readOnly
                                  ? null
                                  : IconButton(
                                      tooltip:
                                          'Remove ${users[id]!.displayName}',
                                      color: context.colors.danger,
                                      onPressed: () =>
                                          bloc.add(EditShiftGuardRemoved(id)),
                                      icon: const Icon(Icons.close),
                                    ),
                            ),
                      ],
                    ),
            ),
            if (!s.readOnly)
              OutlinedButton.icon(
                icon: const Icon(Icons.add),
                label: const Text('Add guard'),
                onPressed: () async {
                  final id = await context.push<String>(
                    '/manage/place/$placeId/add-guard',
                  );
                  if (id != null && context.mounted) {
                    bloc.add(EditShiftGuardAdded(id));
                  }
                },
              ),
            if (!s.readOnly)
              OnlineBuilder(
                builder: (_, online) => OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: context.colors.danger,
                    side: BorderSide(color: context.colors.danger),
                  ),
                  icon: const Icon(Icons.delete_outline),
                  label: Text(
                    shift.source == ShiftSource.manual
                        ? 'Delete edited shift'
                        : 'Delete shift',
                  ),
                  onPressed: s.saving || !online
                      ? null
                      : () async {
                          final ok = await confirmDialog(
                            context,
                            title: 'Delete this shift?',
                            message:
                                'Removed guards will be shown so you can call them. Regenerating can refill the slot.',
                            confirmLabel: 'Delete',
                            danger: true,
                          );
                          if (ok && context.mounted) {
                            bloc.add(const EditShiftDeleted());
                          }
                        },
                ),
              ),
          ],
        );
      },
    );
  }
}

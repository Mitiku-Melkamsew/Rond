import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/time/community_time.dart';
import '../../../../core/time/community_time_format.dart';
import '../../../../core/time/time_formatter.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/app_tile.dart';
import '../../../../core/widgets/gap.dart';
import '../../../../core/widgets/guard_avatar.dart';
import '../../../../core/widgets/info_banner.dart';
import '../../../../core/widgets/section_label.dart';
import '../../../../core/widgets/skeleton_card.dart';
import '../../../../core/widgets/time_pickers.dart';
import '../../../sync/presentation/widgets/online_builder.dart';
import '../../domain/entities/night_rotation_planner.dart';
import '../blocs/night_editor_bloc.dart';
import '../blocs/night_editor_event.dart';
import '../blocs/night_editor_state.dart';

/// Nightly schedule editor: adjust shifts/durations, split hours equally,
/// swap guards/order, and optionally carry forward to coming nights.
class NightEditorPage extends StatelessWidget {
  const NightEditorPage({
    super.key,
    required this.placeId,
    required this.night,
  });

  final String placeId;
  final DateTime night;

  @override
  Widget build(BuildContext context) {
    final normalized = DateTime.utc(night.year, night.month, night.day);
    return BlocProvider(
      create: (_) =>
          sl<NightEditorBloc>(param1: placeId, param2: normalized)
            ..add(NightEditorStarted(placeId: placeId, night: normalized)),
      child: const _NightEditorView(),
    );
  }
}

class _NightEditorView extends StatelessWidget {
  const _NightEditorView();

  Future<void> _pickGuards(
    BuildContext context,
    NightEditorState s,
    int index,
  ) async {
    final d = s.data;
    if (d == null) return;
    final bloc = context.read<NightEditorBloc>();
    final guards = d.activeGuards.isNotEmpty
        ? [...d.activeGuards, ...d.otherGuards]
        : d.allUsers;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => BlocProvider.value(
        value: bloc,
        child: BlocBuilder<NightEditorBloc, NightEditorState>(
          builder: (ctx, cur) {
            final assigned = cur.drafts[index].guardIds;
            return ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(ctx).height * 0.75,
              ),
              child: AppSheet(
                title: 'Assign guards',
                subtitle: 'Tap guards for shift ${index + 1}',
                children: [
                  Flexible(
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: guards.length,
                      itemBuilder: (_, i) {
                        final u = guards[i];
                        final selected = assigned.contains(u.id);
                        final home = d.homePlaceByUser[u.id];
                        return AppTile(
                          padding: const EdgeInsets.symmetric(
                            vertical: AppSpacing.xs,
                          ),
                          leading: GuardAvatar(name: u.displayName),
                          title: u.displayName,
                          subtitle: home == null || home.isEmpty
                              ? u.phone
                              : '${u.phone} · from $home',
                          trailing: Icon(
                            selected
                                ? Icons.check_circle
                                : Icons.circle_outlined,
                            color: selected
                                ? ctx.scheme.primary
                                : ctx.colors.muted,
                          ),
                          onTap: () =>
                              bloc.add(NightEditorGuardToggled(index, u.id)),
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _showSaveScopeSheet(
    BuildContext context,
    NightEditorBloc bloc,
    String nightLabel,
    int shiftCount,
  ) async {
    final shiftWord = shiftCount == 1 ? 'shift' : 'shifts';
    await showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => AppSheet(
        title: 'Save changes',
        subtitle: '$nightLabel · $shiftCount $shiftWord',
        children: [
          AppCard(
            showBorder: true,
            onTap: () {
              Navigator.pop(ctx);
              bloc.add(const NightEditorSaved(applyForward: false));
            },
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'This night only',
                        style: ctx.text.titleMedium,
                      ),
                    ),
                    Text(
                      'Recommended',
                      style: ctx.text.bodySmall?.copyWith(
                        color: ctx.colors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                Gap.xs,
                Text(
                  'Only updates $nightLabel. Coming nights stay as they are.',
                  style: ctx.text.bodySmall?.copyWith(color: ctx.colors.muted),
                ),
              ],
            ),
          ),
          Gap.sm,
          AppCard(
            showBorder: true,
            onTap: () {
              Navigator.pop(ctx);
              bloc.add(const NightEditorSaved(applyForward: true));
            },
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'This night and coming nights',
                  style: ctx.text.titleMedium,
                ),
                Gap.xs,
                Text(
                  'Updates $nightLabel and rotates these $shiftCount $shiftWord forward for the next 30 nights.',
                  style: ctx.text.bodySmall?.copyWith(color: ctx.colors.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final time = context.read<CommunityTime>();
    return BlocConsumer<NightEditorBloc, NightEditorState>(
      listenWhen: (a, b) => !a.saved && b.saved,
      listener: (context, _) => context.pop(),
      builder: (context, s) {
        if (s.loading || s.data == null) {
          return const AppPage(title: 'Edit night', children: [SkeletonList()]);
        }
        final d = s.data!;
        final bloc = context.read<NightEditorBloc>();
        final userNames = {for (final u in d.allUsers) u.id: u.displayName};
        final nightLabel = time.day(
          time.instantFor(
            nightDate: s.night,
            timeOfDay: const Duration(hours: 18),
            dayOffset: 0,
          ),
        );

        return AppPage(
          title: '${d.place.displayName} · $nightLabel',
          bottom: OnlineBuilder(
            builder: (_, online) => FilledButton(
              onPressed: s.saving || !online
                  ? null
                  : () => _showSaveScopeSheet(
                      context,
                      bloc,
                      nightLabel,
                      s.drafts.length,
                    ),
              child: s.saving
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Save'),
            ),
          ),
          children: [
            const OfflineBanner(),
            if (s.error != null) InfoBanner(s.error!, tone: Tone.danger),
            for (final w in s.conflictWarnings)
              InfoBanner(w, tone: Tone.warning),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Quick split watch equally',
                    style: context.text.titleMedium,
                  ),
                  Gap.xs,
                  Text(
                    'Divides the night hours evenly when fewer guards are available.',
                    style: context.text.bodySmall?.copyWith(
                      color: context.colors.muted,
                    ),
                  ),
                  Gap.sm,
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    children: [
                      for (final n in const [1, 2, 3, 4])
                        ActionChip(
                          label: Text('$n ${n == 1 ? 'shift' : 'shifts'}'),
                          onPressed: () =>
                              bloc.add(NightEditorSplitEquallyRequested(n)),
                        ),
                      ActionChip(
                        avatar: const Icon(Icons.add, size: 16),
                        label: const Text('Add shift'),
                        onPressed: () =>
                            bloc.add(const NightEditorShiftAdded()),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            SectionLabel('Shifts (${s.drafts.length})'),
            for (var i = 0; i < s.drafts.length; i++)
              _DraftCard(
                index: i,
                total: s.drafts.length,
                draft: s.drafts[i],
                night: s.night,
                time: time,
                userNames: userNames,
                onPickGuards: () => _pickGuards(context, s, i),
              ),
          ],
        );
      },
    );
  }
}

class _DraftCard extends StatelessWidget {
  const _DraftCard({
    required this.index,
    required this.total,
    required this.draft,
    required this.night,
    required this.time,
    required this.userNames,
    required this.onPickGuards,
  });

  final int index;
  final int total;
  final NightShiftDraft draft;
  final DateTime night;
  final CommunityTime time;
  final Map<String, String> userNames;
  final VoidCallback onPickGuards;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<NightEditorBloc>();
    final startUtc = time.instantFor(
      nightDate: night,
      timeOfDay: draft.startTime,
      dayOffset: draft.startDayOffset,
    );
    final endUtc = startUtc.add(Duration(minutes: draft.durationMinutes));
    final startLocal = time.toLocal(startUtc);
    final endLocal = time.toLocal(endUtc);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Shift ${index + 1} · ${TimeFormatter.range(startLocal, endLocal)}',
                  style: context.text.titleMedium,
                ),
              ),
              if (index > 0)
                IconButton(
                  tooltip: 'Swap guards up',
                  icon: const Icon(Icons.arrow_upward, size: 18),
                  onPressed: () =>
                      bloc.add(NightEditorShiftMoved(index, index - 1)),
                ),
              if (index < total - 1)
                IconButton(
                  tooltip: 'Swap guards down',
                  icon: const Icon(Icons.arrow_downward, size: 18),
                  onPressed: () =>
                      bloc.add(NightEditorShiftMoved(index, index + 1)),
                ),
              if (total > 1)
                IconButton(
                  tooltip: 'Delete shift',
                  icon: Icon(
                    Icons.delete_outline,
                    size: 18,
                    color: context.colors.danger,
                  ),
                  onPressed: () => bloc.add(NightEditorShiftRemoved(index)),
                ),
            ],
          ),
          Gap.sm,
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () async {
                    final t = await showAppTimePicker(
                      context,
                      initialTime: TimeOfDay(
                        hour: startLocal.hour,
                        minute: startLocal.minute,
                      ),
                    );
                    if (t != null) {
                      bloc.add(NightEditorShiftStartPicked(index, t));
                    }
                  },
                  child: Text('Start ${TimeFormatter.time(startLocal)}'),
                ),
              ),
              Gap.sm,
              Expanded(
                child: OutlinedButton(
                  onPressed: () async {
                    final t = await showAppTimePicker(
                      context,
                      initialTime: TimeOfDay(
                        hour: endLocal.hour,
                        minute: endLocal.minute,
                      ),
                    );
                    if (t != null) {
                      bloc.add(NightEditorShiftEndPicked(index, t));
                    }
                  },
                  child: Text('End ${TimeFormatter.time(endLocal)}'),
                ),
              ),
            ],
          ),
          Gap.sm,
          InkWell(
            onTap: onPickGuards,
            borderRadius: BorderRadius.circular(AppRadius.md),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
              child: Row(
                children: [
                  Expanded(
                    child: draft.guardIds.isEmpty
                        ? Text(
                            'Nobody assigned · tap to pick guards',
                            style: context.text.bodyMedium?.copyWith(
                              color: context.colors.danger,
                            ),
                          )
                        : Wrap(
                            spacing: AppSpacing.sm,
                            runSpacing: AppSpacing.xs,
                            children: [
                              for (final gid in draft.guardIds)
                                Chip(
                                  avatar: GuardAvatar(
                                    name: userNames[gid] ?? '?',
                                    size: 24,
                                  ),
                                  label: Text(userNames[gid] ?? '?'),
                                ),
                            ],
                          ),
                  ),
                  Icon(Icons.chevron_right, color: context.colors.muted),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

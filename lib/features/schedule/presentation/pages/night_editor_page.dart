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
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/app_tile.dart';
import '../../../../core/widgets/confirm_dialog.dart';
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

/// SHF-2: one simple, vertical night editor.
///
/// The whole night is one timeline. Dragging a boundary moves the shifts on
/// either side together, so there are never gaps or overlapping shifts.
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
    var query = '';
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => BlocProvider.value(
        value: bloc,
        child: BlocBuilder<NightEditorBloc, NightEditorState>(
          builder: (ctx, cur) {
            final assigned = cur.drafts[index].guardIds;
            return StatefulBuilder(
              builder: (ctx, setSheetState) {
                final filtered = [
                  for (final u in guards)
                    if (query.isEmpty ||
                        u.displayName.toLowerCase().contains(query) ||
                        u.phone.contains(query))
                      u,
                ];
                return ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.sizeOf(ctx).height * 0.78,
                  ),
                  child: AppSheet(
                    title: 'Add guard',
                    subtitle:
                        'Shift ${index + 1} · ${assigned.length} of 3 guards',
                    children: [
                      AppTextField(
                        label: 'Search guards',
                        asSearch: true,
                        onChanged: (v) =>
                            setSheetState(() => query = v.toLowerCase().trim()),
                      ),
                      Gap.sm,
                      Flexible(
                        child: filtered.isEmpty
                            ? const Padding(
                                padding: EdgeInsets.all(AppSpacing.lg),
                                child: Text('No guards match that search.'),
                              )
                            : ListView.builder(
                                shrinkWrap: true,
                                itemCount: filtered.length,
                                itemBuilder: (_, i) {
                                  final u = filtered[i];
                                  final selected = assigned.contains(u.id);
                                  final full = assigned.length >= 3;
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
                                          : full
                                          ? Icons.block
                                          : Icons.circle_outlined,
                                      color: selected
                                          ? ctx.scheme.primary
                                          : ctx.colors.muted,
                                    ),
                                    onTap: selected || !full
                                        ? () => bloc.add(
                                            NightEditorGuardToggled(
                                              index,
                                              u.id,
                                            ),
                                          )
                                        : null,
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  Future<void> _pickBoundary(
    BuildContext context,
    NightEditorState s,
    int boundary,
  ) async {
    final drafts = s.drafts;
    if (drafts.isEmpty) return;
    final minutes = boundary >= drafts.length
        ? _endMinutes(drafts)
        : _startMinutes(drafts[boundary]);
    final initial = TimeOfDay(hour: (minutes ~/ 60) % 24, minute: minutes % 60);
    final picked = await showAppTimePicker(context, initialTime: initial);
    if (picked == null || !context.mounted) return;
    context.read<NightEditorBloc>().add(
      NightEditorBoundaryPicked(boundary, picked),
    );
  }

  Future<void> _confirmReset(BuildContext context, NightEditorBloc bloc) async {
    final ok = await confirmDialog(
      context,
      title: 'Reset this night?',
      message:
          'Guards return to the rotation and the changes to this night are lost.',
      confirmLabel: 'Reset night',
      danger: true,
    );
    if (ok) bloc.add(const NightEditorResetRequested());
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
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              bloc.add(const NightEditorSaved(applyForward: false));
            },
            child: const Text('This night only'),
          ),
          Gap.xs,
          OutlinedButton(
            onPressed: () {
              Navigator.pop(ctx);
              bloc.add(const NightEditorSaved(applyForward: true));
            },
            child: const Text('This night and coming nights'),
          ),
          Gap.sm,
          Text(
            'This night only is recommended. Coming nights keep the guards '
            'they have now.',
            style: ctx.text.bodySmall?.copyWith(color: ctx.colors.muted),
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
        final totalMinutes = s.drafts.isEmpty
            ? 0
            : _endMinutes(s.drafts) - _startMinutes(s.drafts.first);
        final canAddShift =
            s.drafts.isNotEmpty && totalMinutes ~/ (s.drafts.length + 1) >= 30;

        return AppPage(
          title: 'Edit night',
          headingSubtitle: '${d.place.displayName} · $nightLabel',
          actions: [
            PopupMenuButton<String>(
              tooltip: 'Night actions',
              onSelected: (value) {
                if (value == 'reset') _confirmReset(context, bloc);
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'reset', child: Text('Reset this night')),
              ],
            ),
          ],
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
            SectionLabel('Shifts (${s.drafts.length})'),
            for (var i = 0; i < s.drafts.length; i++) ...[
              _ShiftRow(
                index: i,
                total: s.drafts.length,
                draft: s.drafts[i],
                userNames: userNames,
                onPickGuards: () => _pickGuards(context, s, i),
                onPickBoundary: () => _pickBoundary(context, s, i),
                onDelete: () {
                  bloc.add(NightEditorShiftRemoved(i));
                  _showTimesShared(context);
                },
              ),
              if (i < s.drafts.length - 1)
                _BoundaryHandle(
                  tooltip: 'Drag to move this time',
                  onDrag: (delta) =>
                      bloc.add(NightEditorBoundaryDragged(i + 1, delta)),
                ),
            ],
            if (s.drafts.isNotEmpty)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: () => _pickBoundary(context, s, s.drafts.length),
                  child: Text(
                    'Night ends ${_minuteLabel(_endMinutes(s.drafts))}',
                  ),
                ),
              ),
            Gap.xs,
            OutlinedButton.icon(
              onPressed: canAddShift
                  ? () {
                      bloc.add(const NightEditorShiftAdded());
                      _showTimesShared(context);
                    }
                  : null,
              icon: const Icon(Icons.add),
              label: const Text('Add shift'),
            ),
            Text(
              canAddShift
                  ? 'Adding or deleting a shift shares the night equally.'
                  : 'A shift cannot be shorter than 30 minutes.',
              textAlign: TextAlign.center,
              style: context.text.bodySmall?.copyWith(
                color: context.colors.muted,
              ),
            ),
          ],
        );
      },
    );
  }

  void _showTimesShared(BuildContext context) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Times shared equally')));
  }
}

class _ShiftRow extends StatelessWidget {
  const _ShiftRow({
    required this.index,
    required this.total,
    required this.draft,
    required this.userNames,
    required this.onPickGuards,
    required this.onPickBoundary,
    required this.onDelete,
  });

  final int index;
  final int total;
  final NightShiftDraft draft;
  final Map<String, String> userNames;
  final VoidCallback onPickGuards;
  final VoidCallback onPickBoundary;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<NightEditorBloc>();
    final start = _startMinutes(draft);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 74,
            child: InkWell(
              onTap: onPickBoundary,
              borderRadius: BorderRadius.circular(AppRadius.sm),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(_minuteLabel(start), style: context.text.titleMedium),
                    Text(
                      _durationLabel(draft.durationMinutes),
                      style: context.text.bodySmall?.copyWith(
                        color: context.colors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SizedBox(
            width: 18,
            child: Center(
              child: Container(width: 2, color: context.colors.outline),
            ),
          ),
          Gap.xs,
          Expanded(
            child: AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Shift ${index + 1}',
                          style: context.text.titleMedium,
                        ),
                      ),
                      if (total > 1)
                        IconButton(
                          tooltip: 'Delete shift',
                          icon: Icon(
                            Icons.delete_outline,
                            size: 18,
                            color: context.colors.danger,
                          ),
                          onPressed: onDelete,
                        ),
                    ],
                  ),
                  Gap.xs,
                  if (draft.guardIds.isEmpty)
                    InkWell(
                      onTap: onPickGuards,
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.xs,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                'No guard · tap to add',
                                style: context.text.bodyMedium?.copyWith(
                                  color: context.colors.danger,
                                ),
                              ),
                            ),
                            Icon(
                              Icons.add_circle_outline,
                              color: context.colors.danger,
                              size: AppSizes.icon,
                            ),
                          ],
                        ),
                      ),
                    )
                  else ...[
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
                      children: [
                        for (final gid in draft.guardIds)
                          InputChip(
                            avatar: GuardAvatar(
                              name: userNames[gid] ?? '?',
                              size: 24,
                            ),
                            label: Text(userNames[gid] ?? '?'),
                            onPressed: onPickGuards,
                            onDeleted: () =>
                                bloc.add(NightEditorGuardToggled(index, gid)),
                          ),
                      ],
                    ),
                    if (draft.guardIds.length < 3)
                      TextButton.icon(
                        onPressed: onPickGuards,
                        icon: const Icon(Icons.add),
                        label: const Text('Add guard'),
                      ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A draggable divider between two consecutive shifts. Dragging up or down
/// adjusts both shifts together, so the night stays contiguous.
class _BoundaryHandle extends StatefulWidget {
  const _BoundaryHandle({required this.tooltip, required this.onDrag});

  final String tooltip;
  final ValueChanged<int> onDrag;

  @override
  State<_BoundaryHandle> createState() => _BoundaryHandleState();
}

class _BoundaryHandleState extends State<_BoundaryHandle> {
  double _pixels = 0;

  @override
  Widget build(BuildContext context) => MouseRegion(
    cursor: SystemMouseCursors.resizeUpDown,
    child: Tooltip(
      message: widget.tooltip,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onVerticalDragStart: (_) => _pixels = 0,
        onVerticalDragUpdate: (details) {
          _pixels += details.delta.dy;
          // Coalesce tiny finger/mouse movements. This prevents each pointer
          // event from rebuilding the entire night editor and recalculating
          // cross-place conflicts.
          final minutes = ((_pixels / 4).truncate()) * 5;
          if (minutes == 0) return;
          _pixels -= (minutes / 5) * 4;
          widget.onDrag(minutes);
        },
        child: SizedBox(
          height: 28,
          child: Row(
            children: [
              const SizedBox(width: 92),
              Expanded(
                child: Row(
                  children: [
                    Container(
                      height: 2,
                      width: 18,
                      color: context.colors.outline,
                    ),
                    Gap.xs,
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xs,
                      ),
                      decoration: BoxDecoration(
                        color: context.scheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                      child: Icon(
                        Icons.drag_handle,
                        size: 18,
                        color: context.colors.muted,
                      ),
                    ),
                    Gap.xs,
                    Expanded(
                      child: Container(
                        height: 2,
                        color: context.colors.outline,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

int _startMinutes(NightShiftDraft d) =>
    d.startDayOffset * 1440 + d.startTime.inMinutes;

int _endMinutes(List<NightShiftDraft> drafts) =>
    _startMinutes(drafts.last) + drafts.last.durationMinutes;

String _minuteLabel(int minutes) {
  final local = DateTime(2026, 1, 1, (minutes ~/ 60) % 24, minutes % 60);
  return TimeFormatter.time(local, showPeriod: false);
}

String _durationLabel(int minutes) {
  final h = minutes ~/ 60;
  final m = minutes % 60;
  if (h == 0) return '$m min';
  if (m == 0) return '${h}h';
  return '${h}h ${m}m';
}

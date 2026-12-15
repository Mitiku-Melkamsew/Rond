import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/injection.dart';
import '../../../../core/clock/clock.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/time/community_time.dart';
import '../../../../core/time/community_time_format.dart';
import '../../../../core/time/time_formatter.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/app_tile.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/gap.dart';
import '../../../../core/widgets/guard_tile.dart';
import '../../../../core/widgets/info_banner.dart';
import '../../../../core/widgets/skeleton_card.dart';
import '../../../../core/widgets/time_pickers.dart';
import '../../../auth/domain/entities/permissions.dart';
import '../../../auth/presentation/blocs/auth_bloc.dart';
import '../../../auth/presentation/blocs/auth_state.dart';
import '../../../members/domain/entities/app_user.dart';
import '../../../sync/presentation/blocs/sync_status_bloc.dart';
import '../../../sync/presentation/widgets/online_builder.dart';
import '../../domain/entities/night_view.dart';
import '../../domain/entities/shift.dart';
import '../../domain/entities/time_range.dart';
import '../blocs/edit_shift_bloc.dart';
import '../blocs/schedule_bloc.dart';
import '../blocs/schedule_event.dart';
import '../blocs/schedule_state.dart';
import '../widgets/quick_done_sheet.dart';
import '../widgets/quick_replace_sheet.dart';
import '../widgets/shift_card.dart';

/// SHF-1..7: place schedule timeline with quick guard replacement and Done/Undo sheets.
class SchedulePage extends StatelessWidget {
  const SchedulePage({super.key, required this.placeId, this.initialNight});
  final String placeId;
  final DateTime? initialNight;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        sl<ScheduleBloc>()
          ..add(ScheduleStarted(placeId, initialNight: initialNight)),
    child: _View(placeId: placeId),
  );
}

class _View extends StatelessWidget {
  const _View({required this.placeId});
  final String placeId;

  String _nightRouteForDate(DateTime date) {
    final ymd =
        '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    return '/manage/place/$placeId/night?date=$ymd';
  }

  String _nightRoute(CommunityTime time, DateTime utc) {
    final anchor = time.toLocal(utc.subtract(const Duration(hours: 12)));
    return _nightRouteForDate(anchor);
  }

  Future<void> _openQuickSheet(
    BuildContext context,
    Shift s, {
    AppUser? guard,
    required bool canManage,
  }) async {
    final online = context.read<SyncStatusBloc>().state.isOnline;
    final now = sl.isRegistered<Clock>()
        ? sl<Clock>().now()
        : DateTime.now().toUtc();
    final ended = !s.end.isAfter(now);
    if (!canManage || !online || ended || !sl.isRegistered<EditShiftBloc>()) {
      if (guard != null) {
        await showModalBottomSheet<void>(
          context: context,
          builder: (_) => AppSheet(
            title: guard.displayName,
            subtitle: !canManage
                ? 'Tap phone to call.'
                : ended
                ? 'This shift has ended.'
                : 'Connect to edit or replace guards.',
            children: [
              GuardTile(
                name: guard.displayName,
                phone: guard.phone,
                dormant: !guard.isActive,
              ),
              if (canManage && online && !ended) ...[
                Gap.sm,
                OutlinedButton(
                  onPressed: () {
                    final router = GoRouter.of(context);
                    final time = context.read<CommunityTime>();
                    Navigator.pop(context);
                    router.push(_nightRoute(time, s.start));
                  },
                  child: const Text('Edit night'),
                ),
              ],
            ],
          ),
        );
        return;
      }
      if (!ensureOnline(context)) return;
      await context.push(_nightRoute(context.read<CommunityTime>(), s.start));
      return;
    }

    final outcome = await showQuickReplaceSheet(
      context,
      placeId: placeId,
      shift: s,
      replacing: guard,
    );
    if (outcome != null && context.mounted) {
      await showQuickDoneSheet(context, outcome);
    }
  }

  Future<void> _onAction(
    BuildContext context,
    ScheduleBloc bloc,
    ScheduleState s,
    _ScheduleAction action,
  ) async {
    switch (action) {
      case _ScheduleAction.rotation:
        await context.push('/manage/place/$placeId/rotation');
      case _ScheduleAction.create:
        if (!ensureOnline(context)) return;
        await context.push('/manage/place/$placeId/rotation/preview');
      case _ScheduleAction.reset:
        if (!ensureOnline(context)) return;
        final ok = await confirmDialog(
          context,
          title: 'Reset this night?',
          message: 'This night and coming nights go back to the rotation.',
          confirmLabel: 'Reset',
        );
        if (ok && context.mounted) {
          bloc.add(
            ScheduleNightResetRequested(placeId: placeId, fromNight: s.night),
          );
        }
    }
  }

  List<_TimelineEntry> _buildEntries(NightView view) {
    final entries = <_TimelineEntry>[
      for (final sv in view.shifts)
        _TimelineEntry(start: sv.shift.start, shiftView: sv),
    ];
    for (final gap in view.uncovered) {
      final hasMatchingEmptyShift = view.shifts.any(
        (sv) =>
            sv.guards.isEmpty &&
            !sv.shift.start.isAfter(gap.start) &&
            !sv.shift.end.isBefore(gap.end),
      );
      if (!hasMatchingEmptyShift) {
        entries.add(_TimelineEntry(start: gap.start, gap: gap));
      }
    }
    entries.sort((a, b) => a.start.compareTo(b.start));
    return entries;
  }

  @override
  Widget build(BuildContext context) {
    final time = context.read<CommunityTime>();
    final auth = context.watch<AuthBloc?>()?.state;
    final canManage =
        auth is Authenticated &&
        sl<Permissions>().canEditShift(auth.user, placeId);
    return BlocConsumer<ScheduleBloc, ScheduleState>(
      listenWhen: (a, b) => b.feedback != null && a.feedback != b.feedback,
      listener: (context, s) {
        if (s.feedback != null) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(s.feedback!)));
        }
      },
      builder: (context, s) {
        if (s.error != null) {
          return AppPage(
            title: 'Schedule',
            children: [InfoBanner(s.error!, tone: Tone.danger)],
          );
        }
        final view = s.view;
        if (s.loading || view == null) {
          return const AppPage(title: 'Schedule', children: [SkeletonList()]);
        }
        final bloc = context.read<ScheduleBloc>();
        final otherGaps = [
          for (final u in s.upcomingUncovered)
            if (u.night != s.night) u,
        ];
        final timeline = _buildEntries(view);
        final now = sl.isRegistered<Clock>()
            ? sl<Clock>().now()
            : DateTime.now().toUtc();
        final nowLocal = time.toLocal(now.subtract(const Duration(hours: 12)));
        final todayNight = DateTime.utc(
          nowLocal.year,
          nowLocal.month,
          nowLocal.day,
        );

        final tomorrowNight = todayNight.add(const Duration(days: 1));
        final daySubtitle = view.shifts.isEmpty
            ? 'No night yet'
            : s.night == todayNight
            ? 'Today'
            : s.night == tomorrowNight
            ? 'Tomorrow'
            : null;
        final showDateNav = s.hasSlots || view.shifts.isNotEmpty;

        return AppPage(
          title: 'Schedule',
          headingSubtitle: s.place?.displayName,
          actions: [
            if (canManage)
              PopupMenuButton<_ScheduleAction>(
                tooltip: 'More schedule actions',
                onSelected: (a) => _onAction(context, bloc, s, a),
                itemBuilder: (_) => [
                  const PopupMenuItem(
                    value: _ScheduleAction.rotation,
                    child: Row(
                      children: [
                        Icon(Icons.drag_handle, size: 18),
                        SizedBox(width: 12),
                        Text('Edit default shifts'),
                      ],
                    ),
                  ),
                  if (s.hasSlots)
                    const PopupMenuItem(
                      value: _ScheduleAction.create,
                      child: Row(
                        children: [
                          Icon(Icons.calendar_today_outlined, size: 18),
                          SizedBox(width: 12),
                          Text('Create next 30 nights'),
                        ],
                      ),
                    ),
                  if (s.hasSlots)
                    const PopupMenuItem(
                      value: _ScheduleAction.reset,
                      child: Row(
                        children: [
                          Icon(Icons.refresh, size: 18),
                          SizedBox(width: 12),
                          Text('Reset this night'),
                        ],
                      ),
                    ),
                ],
              ),
          ],
          bottom: canManage && view.shifts.isNotEmpty
              ? FilledButton(
                  onPressed: () => context.push(_nightRouteForDate(s.night)),
                  child: const Text('Edit night'),
                )
              : null,
          children: [
            if (showDateNav)
              Row(
                children: [
                  _NavCircleButton(
                    tooltip: 'Previous night',
                    icon: Icons.chevron_left,
                    onPressed: () => bloc.add(const ScheduleDaysMoved(-1)),
                  ),
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      onTap: () async {
                        final picked = await showAppDatePicker(
                          context,
                          initialDate: s.night,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2100),
                        );
                        if (picked != null && context.mounted) {
                          bloc.add(
                            ScheduleNightSelected(
                              DateTime.utc(
                                picked.year,
                                picked.month,
                                picked.day,
                              ),
                            ),
                          );
                        }
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              TimeFormatter.day(s.night),
                              textAlign: TextAlign.center,
                              style: context.text.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (daySubtitle != null)
                              Text(
                                daySubtitle,
                                style: context.text.bodySmall?.copyWith(
                                  color: context.colors.muted,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (s.night != todayNight && s.night != tomorrowNight)
                    TextButton(
                      onPressed: () => bloc.add(const ScheduleTodayRequested()),
                      child: const Text('Today'),
                    ),
                  _NavCircleButton(
                    tooltip: 'Next night',
                    icon: Icons.chevron_right,
                    onPressed: () => bloc.add(const ScheduleDaysMoved(1)),
                  ),
                ],
              ),
            const OfflineBanner(),
            if (view.shifts.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxl),
                child: Column(
                  children: [
                    Text(
                      s.hasSlots ? 'Nothing planned' : 'No schedule yet',
                      textAlign: TextAlign.center,
                      style: context.text.titleLarge,
                    ),
                    Gap.xs,
                    Text(
                      canManage
                          ? (s.hasSlots
                                ? 'Create the next 30 nights from your rotation.'
                                : 'Set up a rotation to create your nights.')
                          : 'No shifts are scheduled for this night.',
                      textAlign: TextAlign.center,
                      style: context.text.bodyMedium?.copyWith(
                        color: context.colors.muted,
                      ),
                    ),
                    if (canManage) ...[
                      Gap.lg,
                      if (s.hasSlots)
                        OutlinedButton.icon(
                          onPressed: () =>
                              context.push('/manage/place/$placeId/rotation'),
                          icon: const Icon(Icons.edit_outlined),
                          label: const Text('Edit default shifts'),
                        ),
                      if (s.hasSlots) Gap.sm,
                      OnlineBuilder(
                        builder: (_, online) => FilledButton(
                          onPressed: !online
                              ? null
                              : () => context.push(
                                  s.hasSlots
                                      ? '/manage/place/$placeId/rotation/preview'
                                      : '/manage/place/$placeId/rotation',
                                ),
                          child: Text(
                            s.hasSlots
                                ? 'Create next 30 nights'
                                : 'Set up new rotation',
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              )
            else ...[
              for (final item in timeline)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 56,
                      child: TimeRailStamp(utc: item.start, time: time),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: item.shiftView != null
                          ? ShiftCard(
                              item.shiftView!,
                              time,
                              () {
                                if (canManage) {
                                  _openQuickSheet(
                                    context,
                                    item.shiftView!.shift,
                                    canManage: canManage,
                                  );
                                }
                              },
                              showAddGuard: canManage,
                              onGuardTap: canManage
                                  ? (_) {}
                                  : (g) => _openQuickSheet(
                                      context,
                                      item.shiftView!.shift,
                                      guard: g,
                                      canManage: false,
                                    ),
                              onAddGuard: canManage
                                  ? () => _openQuickSheet(
                                      context,
                                      item.shiftView!.shift,
                                      canManage: canManage,
                                    )
                                  : null,
                            )
                          : GapTimelineCard(
                              rangeText: time.range(
                                item.gap!.start,
                                item.gap!.end,
                              ),
                              onAddGuard: !canManage || view.shifts.isEmpty
                                  ? null
                                  : () {
                                      final before =
                                          view.shifts
                                              .where(
                                                (v) => !v.shift.start.isAfter(
                                                  item.gap!.start,
                                                ),
                                              )
                                              .lastOrNull ??
                                          view.shifts.firstOrNull;
                                      if (before != null) {
                                        _openQuickSheet(
                                          context,
                                          before.shift,
                                          canManage: canManage,
                                        );
                                      }
                                    },
                            ),
                    ),
                  ],
                ),
            ],
            if (canManage && otherGaps.isNotEmpty)
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${otherGaps.length} ${otherGaps.length == 1 ? 'time' : 'times'} with no guard in the next 30 nights',
                      style: context.text.titleMedium?.copyWith(
                        color: context.colors.warning,
                      ),
                    ),
                    for (final u in otherGaps.take(5))
                      AppTile(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        title:
                            '${TimeFormatter.day(u.night)} · ${time.range(u.range.start, u.range.end)}',
                        trailing: Text(
                          u.shiftId != null ? 'Edit' : 'View',
                          style: context.text.bodyMedium?.copyWith(
                            color: context.scheme.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        onTap: () {
                          if (u.shiftId != null &&
                              context.read<SyncStatusBloc>().state.isOnline) {
                            context.push(_nightRoute(time, u.range.start));
                          } else {
                            bloc.add(ScheduleNightSelected(u.night));
                          }
                        },
                      ),
                  ],
                ),
              )
            else if (canManage &&
                s.ungeneratedNights > 0 &&
                view.shifts.isNotEmpty)
              InfoBanner(
                '${s.ungeneratedNights} upcoming ${s.ungeneratedNights == 1 ? 'night has' : 'nights have'} no schedule yet.',
                tone: Tone.primary,
                icon: Icons.calendar_month_outlined,
              ),
          ],
        );
      },
    );
  }
}

class _NavCircleButton extends StatelessWidget {
  const _NavCircleButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Material(
      color: c.surface,
      shape: CircleBorder(side: BorderSide(color: c.outline)),
      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        icon: Icon(icon, size: 20),
      ),
    );
  }
}

class _TimelineEntry {
  const _TimelineEntry({required this.start, this.shiftView, this.gap});
  final DateTime start;
  final ShiftView? shiftView;
  final TimeRange? gap;
}

enum _ScheduleAction { rotation, create, reset }

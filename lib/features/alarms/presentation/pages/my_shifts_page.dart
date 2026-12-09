import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/injection.dart';
import '../../../../core/clock/clock.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/time/community_time.dart';
import '../../../../core/time/community_time_format.dart';
import '../../../../core/time/ethiopian_calendar.dart';
import '../../../../core/time/time_formatter.dart';
import '../../../../core/widgets/app_account_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/gap.dart';
import '../../../../core/widgets/guard_tile.dart';
import '../../../../core/widgets/section_label.dart';
import '../../../../core/widgets/skeleton_card.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../../auth/presentation/blocs/auth_bloc.dart';
import '../../../auth/presentation/blocs/auth_state.dart';
import '../../../sync/domain/entities/shift_change.dart';
import '../../../sync/presentation/blocs/sync_status_bloc.dart';
import '../../../sync/presentation/blocs/sync_status_event.dart';
import '../../../sync/presentation/widgets/sync_details_banner.dart';
import '../../../sync/presentation/widgets/sync_pill.dart';
import '../../domain/entities/my_shift.dart';
import '../blocs/my_shifts_bloc.dart';
import '../blocs/my_shifts_event.dart';
import '../blocs/my_shifts_state.dart';

/// MYS-1: my upcoming shifts grouped by month, expandable inline, plus change/removal diffs.
class MyShiftsPage extends StatelessWidget {
  const MyShiftsPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<MyShiftsBloc>()..add(const MyShiftsStarted()),
    child: const _MyShiftsView(),
  );
}

class _MyShiftsView extends StatefulWidget {
  const _MyShiftsView();

  @override
  State<_MyShiftsView> createState() => _MyShiftsViewState();
}

class _MyShiftsViewState extends State<_MyShiftsView> {
  final Set<String> _expanded = {};
  final _syncBanner = SyncBannerController();

  @override
  void dispose() {
    _syncBanner.dispose();
    super.dispose();
  }

  static const _gregMonths = [
    'JANUARY',
    'FEBRUARY',
    'MARCH',
    'APRIL',
    'MAY',
    'JUNE',
    'JULY',
    'AUGUST',
    'SEPTEMBER',
    'OCTOBER',
    'NOVEMBER',
    'DECEMBER',
  ];

  String _monthHeader(DateTime utc, CommunityTime time) {
    final local = time.toLocal(utc);
    if (TimeFormatter.useEthiopianCalendar) {
      return EthiopianDate.fromGregorian(local).monthName.toUpperCase();
    }
    return _gregMonths[local.month - 1];
  }

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<MyShiftsBloc, MyShiftsState>(
        builder: (context, state) {
          final time = context.read<CommunityTime>();
          final now = sl.isRegistered<Clock>()
              ? sl<Clock>().now()
              : DateTime.now().toUtc();
          final syncPill = SyncPill(expanded: true, controller: _syncBanner);
          const trailing = AppAccountButton();

          if (state.loading) {
            return AppPage(
              heading: AppStrings.myShifts,
              headingSubtitle: 'Upcoming',
              headingMiddle: syncPill,
              headingTrailing: trailing,
              children: const [SkeletonList(count: 4)],
            );
          }

          if (state.shiftChanges.any((c) => !c.seen)) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) {
                context.read<MyShiftsBloc>().add(const MyShiftsChangesSeen());
              }
            });
          }

          final auth = context.watch<AuthBloc>().state;
          final me = auth is Authenticated ? auth.user : null;
          final isUnavailable = me != null && me.isUnavailableAt(now);
          final c = context.colors;

          final shifts = state.shifts;
          final changesByShiftId = {
            for (final ch in state.shiftChanges) ch.shiftId: ch,
          };
          final removedChanges = [
            for (final ch in state.shiftChanges)
              if (ch.kind == ShiftChangeKind.removed) ch,
          ];

          final entries = <_ShiftEntry>[
            for (final s in shifts)
              _ShiftEntry(
                sortAt: s.shift.start,
                shift: s,
                change: changesByShiftId[s.shift.id],
              ),
            for (final r in removedChanges)
              if (r.oldStart != null &&
                  !shifts.any((s) => s.shift.id == r.shiftId))
                _ShiftEntry(sortAt: r.oldStart!, removed: r),
          ]..sort((a, b) => a.sortAt.compareTo(b.sortAt));

          final children = <Widget>[
            SyncDetailsBanner(controller: _syncBanner),
            if (isUnavailable)
              Container(
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: BoxDecoration(
                  color: c.warningSoft,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  border: Border.all(color: c.warning.withAlpha(70)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'You’re unavailable until ${time.day(me.unavailableUntil!)}',
                      style: context.text.titleMedium?.copyWith(
                        color: c.warning,
                      ),
                    ),
                    Gap.xs,
                    Text(
                      'You won’t get shifts before then.',
                      style: context.text.bodyMedium?.copyWith(
                        color: c.warning,
                      ),
                    ),
                    Gap.md,
                    FilledButton(
                      onPressed: () => context.push('/availability'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, AppSizes.pill),
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                        ),
                      ),
                      child: const Text('Change'),
                    ),
                  ],
                ),
              ),
          ];

          if (entries.isEmpty) {
            children.add(
              SizedBox(
                height: 300,
                child: EmptyState(
                  icon: Icons.calendar_today_outlined,
                  title: 'No shifts yet',
                  message:
                      'Your coordinator hasn’t given you a shift. They’ll appear here.',
                  action: state.coordinator == null
                      ? null
                      : FilledButton.tonalIcon(
                          onPressed: () => launchUrl(
                            Uri(scheme: 'tel', path: state.coordinator!.phone),
                          ),
                          icon: const Icon(
                            Icons.phone_outlined,
                            size: AppSizes.icon,
                          ),
                          label: const Text('Call coordinator'),
                        ),
                ),
              ),
            );
          } else {
            String? lastMonth;
            for (final entry in entries) {
              final month = _monthHeader(entry.sortAt, time);
              if (month != lastMonth) {
                lastMonth = month;
                children.add(SectionLabel(month));
              }
              if (entry.removed != null) {
                children.add(
                  _RemovedShiftCard(change: entry.removed!, time: time),
                );
              } else if (entry.shift != null) {
                final s = entry.shift!;
                final expanded = _expanded.contains(s.shift.id);
                children.add(
                  _ShiftItemCard(
                    shift: s,
                    change: entry.change,
                    now: now,
                    time: time,
                    expanded: expanded,
                    onToggleExpand: () => setState(() {
                      if (expanded) {
                        _expanded.remove(s.shift.id);
                      } else {
                        _expanded.add(s.shift.id);
                      }
                    }),
                  ),
                );
              }
            }
          }

          return AppPage(
            heading: AppStrings.myShifts,
            headingSubtitle: 'Upcoming',
            headingMiddle: syncPill,
            headingTrailing: trailing,
            onRefresh: () async => context.read<SyncStatusBloc?>()?.add(
              const SyncRefreshRequested(),
            ),
            children: children,
          );
        },
      );
}

class _ShiftEntry {
  const _ShiftEntry({required this.sortAt, this.shift, this.change, this.removed});
  final DateTime sortAt;
  final MyShift? shift;
  final ShiftChange? change;
  final ShiftChange? removed;
}

class _ShiftItemCard extends StatelessWidget {
  const _ShiftItemCard({
    required this.shift,
    required this.change,
    required this.now,
    required this.time,
    required this.expanded,
    required this.onToggleExpand,
  });

  final MyShift shift;
  final ShiftChange? change;
  final DateTime now;
  final CommunityTime time;
  final bool expanded;
  final VoidCallback onToggleExpand;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final rel = time.relativeShiftLabel(now, shift.shift.start, shift.shift.end);
    final isToday = rel == 'Today' || !shift.shift.start.isAfter(now);
    final isChanged = change?.kind == ShiftChangeKind.changed;
    final dayText = isToday
        ? 'Tonight · ${time.day(shift.shift.start)}'
        : (rel == 'Tomorrow'
              ? 'Tomorrow · ${time.day(shift.shift.start)}'
              : time.day(shift.shift.start));

    final compNames = shift.companions
        .map((u) => u.displayName.split(' ').first)
        .join(' & ');
    final subLine = isChanged &&
            change?.oldStart != null &&
            change?.oldEnd != null
        ? 'Was ${time.range(change!.oldStart!, change!.oldEnd!, showPeriod: false)}. Now ${time.range(shift.shift.start, shift.shift.end, showPeriod: false)}.'
        : (compNames.isEmpty ? 'Watching solo' : 'With $compNames');

    final canExpand = shift.companions.isNotEmpty;

    return AppCard(
      color: isToday && !isChanged ? c.primarySoft : c.surface,
      borderColor: isChanged
          ? c.warning.withAlpha(150)
          : (isToday ? c.primaryBorder : null),
      padding: const EdgeInsets.all(AppSpacing.lg),
      onTap: canExpand ? onToggleExpand : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  dayText,
                  style: context.text.bodyMedium?.copyWith(color: c.muted),
                ),
              ),
              if (isChanged) ...[
                const StatusChip('Updated', tone: Tone.primary),
              ] else if (rel != null) ...[
                StatusChip(
                  rel,
                  tone: !shift.shift.start.isAfter(now)
                      ? Tone.success
                      : Tone.primary,
                ),
              ],
            ],
          ),
          Gap.xs,
          Row(
            children: [
              Expanded(
                child: Text(
                  time.range(shift.shift.start, shift.shift.end, showPeriod: false),
                  style: context.text.headlineMedium?.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              if (isChanged) ...[
                const StatusChip('Time changed', tone: Tone.warning),
                if (canExpand) Gap.sm,
              ],
              if (canExpand)
                Icon(
                  expanded
                      ? Icons.keyboard_arrow_up_rounded
                      : Icons.keyboard_arrow_down_rounded,
                  color: c.muted,
                ),
            ],
          ),
          Gap.xs,
          Text(
            '${shift.placeName} · $subLine',
            style: context.text.bodyMedium?.copyWith(color: c.muted),
          ),
          if (expanded && canExpand) ...[
            Gap.md,
            for (var i = 0; i < shift.companions.length; i++)
              Padding(
                padding: EdgeInsets.only(
                  bottom: i == shift.companions.length - 1 ? 0 : AppSpacing.xs,
                ),
                child: Container(
                  decoration: BoxDecoration(
                    color: c.surfaceSubtle,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: GuardTile(
                    name: shift.companions[i].displayName,
                    phone: shift.companions[i].phone,
                    dormant: !shift.companions[i].isActive,
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _RemovedShiftCard extends StatelessWidget {
  const _RemovedShiftCard({required this.change, required this.time});
  final ShiftChange change;
  final CommunityTime time;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AppCard(
      color: c.surface,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  change.oldStart == null
                      ? change.placeName
                      : time.day(change.oldStart!),
                  style: context.text.bodyMedium?.copyWith(color: c.muted),
                ),
              ),
              const StatusChip('Removed', tone: Tone.neutral),
            ],
          ),
          Gap.xs,
          if (change.oldStart != null && change.oldEnd != null)
            Text(
              time.range(change.oldStart!, change.oldEnd!, showPeriod: false),
              style: context.text.headlineMedium?.copyWith(
                color: c.muted,
                decoration: TextDecoration.lineThrough,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          Gap.xs,
          Text(
            'Your coordinator removed this shift.',
            style: context.text.bodyMedium?.copyWith(color: c.muted),
          ),
        ],
      ),
    );
  }
}

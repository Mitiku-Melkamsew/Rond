import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/injection.dart';
import '../../../../app/router.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_account_button.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/app_tile.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/grouped_card.dart';
import '../../../../core/widgets/info_banner.dart';
import '../../../../core/widgets/section_label.dart';
import '../../../../core/widgets/skeleton_card.dart';
import '../../../auth/domain/entities/permissions.dart';
import '../../../auth/presentation/blocs/auth_bloc.dart';
import '../../../auth/presentation/blocs/auth_state.dart';
import '../../../places/domain/entities/place_admin_item.dart';
import '../../../sync/domain/entities/shift_change.dart';
import '../../../sync/domain/repositories/sync_repository.dart';
import '../../../sync/presentation/blocs/sync_status_bloc.dart';
import '../../../sync/presentation/blocs/sync_status_event.dart';
import '../../../sync/presentation/widgets/online_builder.dart';
import '../../../sync/presentation/widgets/sync_details_banner.dart';
import '../../../sync/presentation/widgets/sync_pill.dart';
import '../blocs/manage_dashboard_bloc.dart';
import '../blocs/manage_dashboard_event.dart';
import '../blocs/manage_dashboard_state.dart';

/// Exception-based dashboard for general admins and coordinators:
/// needs attention first, then places, people, and settings.
class ManagePage extends StatefulWidget {
  const ManagePage({super.key});

  @override
  State<ManagePage> createState() => _ManagePageState();
}

class _ManagePageState extends State<ManagePage> {
  final _syncBanner = SyncBannerController();
  late final _shiftChanges = sl<SyncRepository>().watchShiftChanges();

  @override
  void dispose() {
    _syncBanner.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthBloc>().state;
    if (auth is! Authenticated) return const SizedBox.shrink();
    final user = auth.user;
    final perms = sl<Permissions>();
    final canAddPlace = perms.canManagePlaces(user);

    return BlocProvider(
      create: (_) =>
          sl<ManageDashboardBloc>()..add(const ManageDashboardStarted()),
      child: BlocBuilder<ManageDashboardBloc, ManageDashboardState>(
        builder: (context, s) {
          final managed = [
            for (final item in s.items)
              if (user.canManagePlace(item.place.id)) item,
          ];
          final attention = _attentionFor(managed);
          final guards = managed.fold<int>(
            0,
            (sum, item) => sum + item.guardCount,
          );
          final gaps = managed.fold<int>(
            0,
            (sum, item) => sum + item.uncoveredCount,
          );
          final adminTiles = <Widget>[
            if (managed.isNotEmpty && perms.canManagePlaces(user))
              AppTile(
                title: "Tonight's timeline",
                subtitle: 'Who is on duty in every place',
                showChevron: true,
                onTap: () => context.push('/manage/tonight'),
              ),
            if (perms.canManageUsers(user))
              AppTile(
                title: 'Users',
                subtitle: 'Add guards & coordinators, reset passwords',
                showChevron: true,
                onTap: () => context.push('/manage/users'),
              ),
            if (perms.canEditTimeZone(user))
              AppTile(
                title: 'Community time zone',
                subtitle: 'Set shared time zone for shifts & alarms',
                showChevron: true,
                onTap: () => context.push('/manage/time-zone'),
              ),
          ];
          return AppPage(
            heading: AppStrings.manage,
            headingMiddle: SyncPill(expanded: true, controller: _syncBanner),
            headingTrailing: const AppAccountButton(),
            onRefresh: () async => context.read<SyncStatusBloc?>()?.add(
              const SyncRefreshRequested(),
            ),
            children: [
              SyncDetailsBanner(controller: _syncBanner),
              if (!s.loading && managed.isNotEmpty) ...[
                Text(
                  '${managed.length} ${managed.length == 1 ? 'place' : 'places'} · '
                  '$guards ${guards == 1 ? 'guard' : 'guards'}'
                  '${gaps > 0 ? ' · $gaps ${gaps == 1 ? 'gap' : 'gaps'}' : ''}',
                  style: context.text.bodyMedium?.copyWith(
                    color: context.colors.muted,
                  ),
                ),
              ],
              if (attention.isNotEmpty) _NeedsAttentionCard(attention),
              Row(
                children: [
                  Expanded(child: SectionLabel('Places (${managed.length})')),
                  if (canAddPlace)
                    TextButton.icon(
                      onPressed: () => ensureOnline(context)
                          ? context.push('/manage/places/add')
                          : null,
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Add place'),
                    ),
                ],
              ),
              if (s.loading)
                const SkeletonList()
              else if (managed.isEmpty)
                SizedBox(
                  height: 220,
                  child: EmptyState(
                    icon: Icons.home_outlined,
                    title: 'No places yet',
                    message: canAddPlace
                        ? 'Tap Add place to create your first watch location.'
                        : 'Ask a general admin to assign you to a place.',
                  ),
                )
              else
                StreamBuilder<List<ShiftChange>>(
                  stream: _shiftChanges,
                  initialData: const [],
                  builder: (context, snapshot) {
                    final updatedPlaceIds = {
                      for (final change in snapshot.data ?? const [])
                        if (!change.seen && !change.forMe) change.placeId,
                    };
                    return Column(
                      children: [
                        if (snapshot.hasError)
                          InfoBanner(
                            'Could not load place updates: ${snapshot.error}',
                            tone: Tone.warning,
                          ),
                        GroupedCard(
                          children: [
                            for (final item in managed)
                              _PlaceHealthRow(
                                item,
                                hasNewUpdate: updatedPlaceIds.contains(
                                  item.place.id,
                                ),
                              ),
                          ],
                        ),
                      ],
                    );
                  },
                ),
              if (adminTiles.isNotEmpty) ...[
                const SectionLabel('Admin'),
                GroupedCard(children: adminTiles),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _PlaceHealthRow extends StatelessWidget {
  const _PlaceHealthRow(this.item, {this.hasNewUpdate = false});
  final PlaceAdminItem item;
  final bool hasNewUpdate;

  @override
  Widget build(BuildContext context) {
    final gaps = item.uncoveredCount;
    final notMade = item.slotCount > 0 && !item.generatedAny;
    final noCoordinator = item.coordinators.isEmpty;
    return AppTile(
      leading: hasNewUpdate
          ? Tooltip(
              message: 'New place update',
              child: Container(
                key: const ValueKey('new-place-update'),
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  color: context.colors.danger,
                  shape: BoxShape.circle,
                ),
              ),
            )
          : null,
      title: item.place.displayName,
      subtitle:
          '${item.guardCount} ${item.guardCount == 1 ? 'guard' : 'guards'} · '
          '${noCoordinator ? 'No coordinator' : 'Run by ${item.coordinators.map((c) => c.displayName).join(', ')}'}',
      subtitleTone: noCoordinator ? Tone.warning : null,
      badge: gaps > 0
          ? '$gaps ${gaps == 1 ? 'gap' : 'gaps'}'
          : notMade
          ? 'Not made'
          : null,
      badgeTone: gaps > 0 || notMade ? Tone.warning : Tone.neutral,
      showChevron: true,
      onTap: () => context.push('/manage/place/${item.place.id}'),
    );
  }
}

class _NeedsAttentionCard extends StatefulWidget {
  const _NeedsAttentionCard(this.attention);
  final List<_Attention> attention;

  @override
  State<_NeedsAttentionCard> createState() => _NeedsAttentionCardState();
}

class _NeedsAttentionCardState extends State<_NeedsAttentionCard> {
  bool _showAll = false;

  @override
  Widget build(BuildContext context) {
    final visible = _showAll
        ? widget.attention
        : widget.attention.take(5).toList();
    final hasMore = widget.attention.length > 5;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: SectionLabel(
                'Needs attention (${widget.attention.length})',
              ),
            ),
            if (hasMore)
              TextButton(
                onPressed: () => setState(() => _showAll = !_showAll),
                child: Text(
                  _showAll
                      ? 'Show fewer'
                      : 'Show all (${widget.attention.length})',
                ),
              ),
          ],
        ),
        GroupedCard(
          children: [
            for (final a in visible)
              AppTile(
                title: a.item.place.displayName,
                subtitle: a.message,
                subtitleTone: a.tone,
                trailing: TextButton(
                  onPressed: () => context.push(a.route),
                  child: Text(a.action),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _Attention {
  const _Attention(this.item, this.message, this.action, this.route, this.tone);
  final PlaceAdminItem item;
  final String message;
  final String action;
  final String route;
  final Tone tone;
}

List<_Attention> _attentionFor(List<PlaceAdminItem> items) {
  final out = <_Attention>[];
  for (final item in items) {
    final id = item.place.id;
    if (item.uncoveredCount > 0) {
      final n = item.uncoveredCount;
      out.add(
        _Attention(
          item,
          '$n ${n == 1 ? 'time' : 'times'} with no guard in the next 30 nights',
          'Fix',
          placeScheduleRoute(id, item.firstGapNight),
          Tone.warning,
        ),
      );
    } else if (item.slotCount == 0) {
      out.add(
        _Attention(
          item,
          'No rotation yet',
          'Set up',
          '/manage/place/$id/rotation',
          Tone.primary,
        ),
      );
    } else if (!item.generatedAny) {
      out.add(
        _Attention(
          item,
          'Next 30 nights not created',
          'Create',
          '/manage/place/$id/rotation/preview',
          Tone.primary,
        ),
      );
    }
    if (item.coordinators.isEmpty) {
      out.add(
        _Attention(
          item,
          'No coordinator assigned',
          'Assign',
          '/manage/place/$id/members',
          Tone.warning,
        ),
      );
    }
  }
  return out;
}

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/injection.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/text/name_casing.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/time/community_time.dart';
import '../../../../core/time/community_time_format.dart';
import '../../../../core/widgets/app_account_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_filter_chips.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/gap.dart';
import '../../../../core/widgets/section_label.dart';
import '../../../../core/widgets/skeleton_card.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../../auth/presentation/blocs/auth_bloc.dart';
import '../../../auth/presentation/blocs/auth_state.dart';
import '../../../sync/presentation/blocs/sync_status_bloc.dart';
import '../../../sync/presentation/blocs/sync_status_event.dart';
import '../../../sync/presentation/widgets/online_builder.dart';
import '../../../sync/presentation/widgets/sync_details_banner.dart';
import '../../../sync/presentation/widgets/sync_pill.dart';
import '../../domain/entities/feed_item.dart';
import '../blocs/news_bloc.dart';
import '../blocs/news_event.dart';
import '../blocs/news_state.dart';

/// ANN-3: announcements for all places and my places. Managers can compose,
/// edit or delete (ANN-1, ANN-2).
class NewsPage extends StatelessWidget {
  const NewsPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<NewsBloc>()..add(const NewsStarted()),
    child: const _NewsView(),
  );
}

class _NewsView extends StatefulWidget {
  const _NewsView();

  @override
  State<_NewsView> createState() => _NewsViewState();
}

class _NewsViewState extends State<_NewsView> {
  final _syncBanner = SyncBannerController();

  /// false = "My place" (my places and announcements to everyone), true = all.
  bool _all = false;

  @override
  void dispose() {
    _syncBanner.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthBloc>().state;
    final canCompose = auth is Authenticated && auth.user.canManageAnything;
    return BlocConsumer<NewsBloc, NewsState>(
      listener: (context, s) {
        if (s.error != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(s.error!),
              backgroundColor: context.colors.danger,
            ),
          );
          context.read<NewsBloc>().add(const NewsFeedbackCleared());
        }
      },
      builder: (context, s) {
        final trailing = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (canCompose) ...[
              IconButton(
                tooltip: 'New announcement',
                onPressed: () => context.push('/announcement/new'),
                icon: Icon(Icons.add, color: context.colors.muted),
              ),
              Gap.xs,
            ],
            const AppAccountButton(),
          ],
        );
        final syncPill = SyncPill(expanded: true, controller: _syncBanner);
        if (s.loading) {
          return AppPage(
            heading: AppStrings.news,
            headingMiddle: syncPill,
            headingTrailing: trailing,
            children: const [SkeletonList()],
          );
        }
        final time = context.read<CommunityTime>();
        final visible = _all
            ? s.items
            : s.items
                  .where((i) => i.isMine || i.announcement.placeId == null)
                  .toList();
        return AppPage(
          heading: AppStrings.news,
          headingMiddle: syncPill,
          headingTrailing: trailing,
          onRefresh: () async => context.read<SyncStatusBloc?>()?.add(
            const SyncRefreshRequested(),
          ),
          children: [
            SyncDetailsBanner(controller: _syncBanner),
            AppFilterChips<bool>(
              expand: true,
              selected: _all,
              options: const [
                AppFilterOption(value: false, label: 'My place'),
                AppFilterOption(value: true, label: 'All places'),
              ],
              onSelected: (v) => setState(() => _all = v),
            ),
            if (visible.isEmpty)
              const SizedBox(
                height: 320,
                child: EmptyState(
                  icon: Icons.notifications_outlined,
                  title: 'No announcements',
                  message: 'Notices from your coordinator appear here.',
                ),
              ),
            if (_all)
              for (final g in groupFeedByPlace(visible)) ...[
                SectionLabel(g.$1),
                for (final item in g.$2)
                  _AnnouncementCard(
                    item: item,
                    time: time,
                    onMenu: (action) => _menu(context, action, item),
                  ),
              ]
            else
              for (final item in visible)
                _AnnouncementCard(
                  item: item,
                  time: time,
                  onMenu: (action) => _menu(context, action, item),
                ),
          ],
        );
      },
    );
  }

  Future<void> _menu(BuildContext context, String action, FeedItem item) async {
    if (!ensureOnline(context)) return;
    if (action == 'edit') {
      context.push('/announcement/edit', extra: item.announcement);
      return;
    }
    final ok = await confirmDialog(
      context,
      title: 'Delete announcement?',
      message: 'It disappears for everyone.',
      confirmLabel: 'Delete',
      danger: true,
    );
    if (ok && context.mounted) {
      context.read<NewsBloc>().add(NewsDeleteRequested(item.announcement.id));
    }
  }
}

class _AnnouncementCard extends StatefulWidget {
  const _AnnouncementCard({
    required this.item,
    required this.time,
    required this.onMenu,
  });

  final FeedItem item;
  final CommunityTime time;
  final ValueChanged<String> onMenu;

  @override
  State<_AnnouncementCard> createState() => _AnnouncementCardState();
}

class _AnnouncementCardState extends State<_AnnouncementCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final body = item.announcement.body;
    final canExpand = body.length > 160 || body.contains('\n');
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  item.announcement.title,
                  style: context.text.titleMedium,
                ),
              ),
              StatusChip(
                item.placeName == null
                    ? 'All places'
                    : NameCasing.titleCase(item.placeName!),
                tone: item.placeName == null ? Tone.primary : Tone.success,
              ),
              if (item.canManage)
                PopupMenuButton<String>(
                  onSelected: widget.onMenu,
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'edit', child: Text('Edit')),
                    PopupMenuItem(value: 'delete', child: Text('Delete')),
                  ],
                ),
            ],
          ),
          Gap.xs,
          Text(
            body,
            maxLines: _expanded ? null : 3,
            overflow: _expanded ? null : TextOverflow.ellipsis,
            style: context.text.bodyMedium?.copyWith(
              color: context.colors.muted,
            ),
          ),
          if (canExpand)
            TextButton(
              onPressed: () => setState(() => _expanded = !_expanded),
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: const Size(0, 32),
                alignment: Alignment.centerLeft,
              ),
              child: Text(_expanded ? 'Show less' : 'Read more'),
            ),
          Gap.xs,
          Text(
            '${widget.time.day(item.announcement.createdAt)}, ${widget.time.clock(item.announcement.createdAt)}',
            style: context.text.bodySmall?.copyWith(
              color: context.colors.muted,
            ),
          ),
        ],
      ),
    );
  }
}

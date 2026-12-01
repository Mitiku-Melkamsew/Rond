import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/injection.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/text/name_casing.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/time/community_time.dart';
import '../../../../core/time/community_time_format.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/gap.dart';
import '../../../../core/widgets/skeleton_card.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../../sync/presentation/widgets/online_builder.dart';
import '../../domain/entities/feed_item.dart';
import '../blocs/news_bloc.dart';
import '../blocs/news_event.dart';
import '../blocs/news_state.dart';

/// ANN-3: announcements for all places and my places. Managers can edit or delete (ANN-1, ANN-2).
class NewsPage extends StatelessWidget {
  const NewsPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<NewsBloc>()..add(const NewsStarted()),
    child: const _NewsView(),
  );
}

class _NewsView extends StatelessWidget {
  const _NewsView();

  @override
  Widget build(BuildContext context) => BlocConsumer<NewsBloc, NewsState>(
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
      if (s.loading) {
        return const AppPage(
          heading: AppStrings.announcements,
          children: [SkeletonList()],
        );
      }
      final time = context.read<CommunityTime>();
      return AppPage(
        heading: AppStrings.announcements,
        headingTrailing: IconButton(
          tooltip: 'Account',
          onPressed: () => context.push('/account'),
          icon: Icon(
            Icons.account_circle_outlined,
            color: context.colors.muted,
          ),
        ),
        children: [
          if (s.items.isEmpty)
            const SizedBox(
              height: 320,
              child: EmptyState(
                icon: Icons.notifications_outlined,
                title: 'No announcements',
                message: 'Notices from your coordinator appear here.',
              ),
            ),
          for (final item in s.items)
            AppCard(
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
                        tone: item.placeName == null
                            ? Tone.accent
                            : Tone.success,
                      ),
                      if (item.canManage)
                        PopupMenuButton<String>(
                          onSelected: (v) => _menu(context, v, item),
                          itemBuilder: (_) => const [
                            PopupMenuItem(value: 'edit', child: Text('Edit')),
                            PopupMenuItem(
                              value: 'delete',
                              child: Text('Delete'),
                            ),
                          ],
                        ),
                    ],
                  ),
                  Gap.xs,
                  Text(
                    item.announcement.body,
                    style: context.text.bodyMedium?.copyWith(
                      color: context.colors.muted,
                    ),
                  ),
                  Gap.sm,
                  Text(
                    '${time.day(item.announcement.createdAt)}, ${time.clock(item.announcement.createdAt)}',
                    style: context.text.bodySmall?.copyWith(
                      color: context.colors.muted,
                    ),
                  ),
                ],
              ),
            ),
        ],
      );
    },
  );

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

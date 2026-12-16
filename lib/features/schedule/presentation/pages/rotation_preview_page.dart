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
import '../../../../core/widgets/info_banner.dart';
import '../../../../core/widgets/skeleton_card.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../../sync/presentation/widgets/online_builder.dart';
import '../blocs/rotation_preview_bloc.dart';
import '../blocs/rotation_preview_event.dart';
import '../blocs/rotation_preview_state.dart';

/// ROT-1: review the next nights before anything is saved.
class RotationPreviewPage extends StatelessWidget {
  const RotationPreviewPage({
    super.key,
    required this.placeId,
    this.initialLineup,
  });

  final String placeId;
  final Map<String, int>? initialLineup;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<RotationPreviewBloc>()
      ..add(
        RotationPreviewStarted(
          placeId: placeId,
          initialLineup: initialLineup ?? const {},
        ),
      ),
    child: const _View(),
  );
}

class _View extends StatelessWidget {
  const _View();

  @override
  Widget build(BuildContext context) {
    final time = context.read<CommunityTime>();
    return BlocConsumer<RotationPreviewBloc, RotationPreviewState>(
      listenWhen: (a, b) => a.affected == null && b.affected != null,
      listener: (context, s) {
        if (s.affected!.isEmpty) {
          context.pop();
        } else {
          context.pushReplacement('/affected', extra: s.affected);
        }
      },
      builder: (context, s) {
        if (s.loading) {
          return const AppPage(
            title: 'Preview schedule',
            children: [SkeletonList()],
          );
        }
        final p = s.preview;
        if (p == null) {
          return AppPage(
            title: 'Preview schedule',
            children: [
              InfoBanner(
                s.error ?? 'Could not build the preview',
                tone: Tone.danger,
              ),
            ],
          );
        }
        return AppPage(
          title: 'Preview',
          headingSubtitle: 'Next 30 nights · nothing saved yet',
          bottom: OnlineBuilder(
            builder: (_, online) => Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: s.applying ? null : () => context.pop(),
                    child: const Text('Back'),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: FilledButton(
                    onPressed: s.applying || !online
                        ? null
                        : () => context.read<RotationPreviewBloc>().add(
                            const RotationPreviewApplied(),
                          ),
                    child: s.applying
                        ? const SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Create 30 nights'),
                  ),
                ),
              ],
            ),
          ),
          children: [
            Text(
              'Continues from tonight. Nothing is saved yet. ${p.changedCount} shifts change.',
              style: context.text.bodyMedium?.copyWith(
                color: context.colors.muted,
              ),
            ),
            const OfflineBanner(),
            if (s.error != null) InfoBanner(s.error!, tone: Tone.danger),
            if (p.uncoveredCount > 0)
              InfoBanner(
                '${p.uncoveredCount} ${p.uncoveredCount == 1 ? 'time' : 'times'} with no guard in the next 30 nights. You can fix them after applying.',
              ),
            for (final n in p.nights)
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      TimeFormatter.day(n.date),
                      style: context.text.titleMedium,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    for (final u in n.uncovered)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                        child: Text(
                          'No guard: ${time.range(u.start, u.end)}',
                          style: context.text.bodySmall?.copyWith(
                            color: context.colors.warning,
                          ),
                        ),
                      ),
                    for (final l in n.lines)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.xs,
                        ),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 150,
                              child: Text(
                                time.range(l.start, l.end),
                                style: context.text.bodyMedium?.copyWith(
                                  color: context.colors.muted,
                                ),
                              ),
                            ),
                            Expanded(
                              child: Text(
                                l.uncovered
                                    ? 'No guard'
                                    : l.guardNames.join(', '),
                                style: context.text.bodyLarge?.copyWith(
                                  color: l.uncovered
                                      ? context.colors.danger
                                      : null,
                                ),
                              ),
                            ),
                            if (l.uncovered)
                              const StatusChip('No guard', tone: Tone.danger)
                            else if (l.changed)
                              const StatusChip('Changed', tone: Tone.primary),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/injection.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/time/community_time.dart';
import '../../../../core/widgets/gap.dart';
import '../../../../core/widgets/rond_brand_mark.dart';
import '../../../sync/presentation/blocs/sync_status_bloc.dart';
import '../../../sync/presentation/blocs/sync_status_event.dart';
import '../../../sync/presentation/blocs/sync_status_state.dart';
import '../../../sync/presentation/sync_presentation.dart';

/// Branded launch screen covering Launch, Opening, First-time offline, and Taking longer states.
class SplashPage extends StatefulWidget {
  const SplashPage({
    super.key,
    this.slowThreshold = const Duration(seconds: 4),
  });

  final Duration slowThreshold;

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  Timer? _timer;
  bool _takingLonger = false;

  @override
  void initState() {
    super.initState();
    _armTimer();
  }

  void _armTimer() {
    _timer?.cancel();
    _timer = Timer(widget.slowThreshold, () {
      if (mounted) setState(() => _takingLonger = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      body: SafeArea(
        child: BlocBuilder<SyncStatusBloc, SyncStatus>(
          builder: (context, sync) {
            final hasSaved = sync.lastSyncedAt != null;
            final offlineFirstTime = !sync.isOnline && !hasSaved;
            final showSlow = _takingLonger && hasSaved;
            final lastText = hasSaved
                ? SyncPresentation.from(
                    sync,
                    now: nowUtc(),
                    time: context.read<CommunityTime>(),
                  ).detail
                : null;

            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AppSizes.maxContentWidth,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(AppSizes.pagePadding),
                  child: Column(
                    children: [
                      const Spacer(),
                      const RondBrandMark(),
                      Gap.lg,
                      Text(
                        AppStrings.appName,
                        style: context.text.headlineLarge?.copyWith(
                          color: c.primary,
                          fontWeight: AppWeight.bold,
                        ),
                      ),
                      Gap.xs,
                      Text(
                        AppStrings.tagline,
                        style: context.text.bodyLarge?.copyWith(color: c.muted),
                      ),
                      Gap.xl,
                      if (offlineFirstTime)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          decoration: BoxDecoration(
                            color: c.warningSoft,
                            borderRadius: BorderRadius.circular(AppRadius.lg),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'No internet',
                                style: context.text.titleMedium?.copyWith(
                                  color: c.warning,
                                ),
                              ),
                              Gap.xs,
                              Text(
                                'Connect to the internet to log in for the first time.',
                                style: context.text.bodyMedium?.copyWith(
                                  color: c.warning,
                                ),
                              ),
                            ],
                          ),
                        )
                      else if (showSlow)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          decoration: BoxDecoration(
                            color: c.surface,
                            borderRadius: BorderRadius.circular(AppRadius.lg),
                            border: Border.all(color: c.outline),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Taking longer than usual',
                                style: context.text.titleMedium,
                              ),
                              Gap.xs,
                              Text(
                                'Your saved schedule is ready. Last updated $lastText.',
                                style: context.text.bodyMedium?.copyWith(
                                  color: c.muted,
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox.square(
                              dimension: AppSizes.icon,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: c.muted,
                              ),
                            ),
                            Gap.md,
                            Text(
                              'Opening your night…',
                              style: context.text.bodyLarge?.copyWith(
                                color: c.muted,
                              ),
                            ),
                          ],
                        ),
                      const Spacer(),
                      if (offlineFirstTime)
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: () {
                              context.read<SyncStatusBloc>().add(
                                const SyncRefreshRequested(),
                              );
                            },
                            child: const Text('Try again'),
                          ),
                        )
                      else if (showSlow) ...[
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: () => context.go('/places'),
                            child: const Text('Open saved schedule'),
                          ),
                        ),
                        Gap.sm,
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton(
                            onPressed: () {
                              setState(() => _takingLonger = false);
                              _armTimer();
                              context.read<SyncStatusBloc>().add(
                                const SyncRefreshRequested(),
                              );
                            },
                            child: const Text('Keep trying'),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/clock/clock.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/time/community_time.dart';
import '../blocs/sync_status_bloc.dart';
import '../blocs/sync_status_event.dart';
import '../blocs/sync_status_state.dart';
import '../sync_presentation.dart';
import 'sync_details_banner.dart';

/// Header pill: sync state on the first line, exact last-synced time on the second.
/// Ticks live while a retry countdown is active.
class SyncPill extends StatefulWidget {
  const SyncPill({
    super.key,
    this.onTap,
    this.controller,
    this.expanded = false,
    this.clock = const SystemClock(),
  });

  final VoidCallback? onTap;
  final SyncBannerController? controller;
  final bool expanded;
  final Clock clock;

  @override
  State<SyncPill> createState() => _SyncPillState();
}

class _SyncPillState extends State<SyncPill> {
  Timer? _ticker;

  void _syncTicker(bool needsTick) {
    if (needsTick && _ticker == null) {
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
    } else if (!needsTick && _ticker != null) {
      _ticker?.cancel();
      _ticker = null;
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bloc = _maybeBloc(context);
    if (bloc == null) return const SizedBox.shrink();
    final time = context.read<CommunityTime>();
    return BlocBuilder<SyncStatusBloc, SyncStatus>(
      bloc: bloc,
      builder: (context, s) {
        _syncTicker(s.isOnline && s.failure != null && s.nextRetryAt != null);
        final p = SyncPresentation.from(s, now: widget.clock.now(), time: time);
        final c = context.colors;
        final fg = c.tone(p.tone);
        final radius = BorderRadius.circular(AppRadius.md);
        final VoidCallback? action =
            widget.onTap ??
            (widget.controller != null
                ? () => widget.controller!.toggleOrRefresh(
                    s,
                    p,
                    () => bloc.add(const SyncRefreshRequested()),
                  )
                : (s.isSyncing
                      ? null
                      : () => bloc.add(const SyncRefreshRequested())));
        return Semantics(
          button: true,
          label: '${p.title}. ${p.detail}',
          excludeSemantics: true,
          child: Material(
            color: c.container(p.tone),
            borderRadius: radius,
            child: InkWell(
              borderRadius: radius,
              onTap: action,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: AppSizes.pill),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.xs,
                  ),
                  child: Row(
                    mainAxisSize: widget.expanded
                        ? MainAxisSize.max
                        : MainAxisSize.min,
                    children: [
                      _icon(p.kind, fg),
                      const SizedBox(width: AppSpacing.sm),
                      Flexible(
                        fit: widget.expanded ? FlexFit.tight : FlexFit.loose,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              p.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.text.labelSmall?.copyWith(
                                color: fg,
                                height: 1.2,
                              ),
                            ),
                            Text(
                              p.detail,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.text.bodySmall?.copyWith(
                                color: fg,
                                height: 1.2,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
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
          ),
        );
      },
    );
  }

  static SyncStatusBloc? _maybeBloc(BuildContext context) {
    try {
      return context.read<SyncStatusBloc>();
    } catch (_) {
      return null;
    }
  }

  Widget _icon(SyncKind kind, Color fg) {
    if (kind == SyncKind.syncing) {
      return SizedBox.square(
        dimension: AppSizes.icon,
        child: CircularProgressIndicator(strokeWidth: 2, color: fg),
      );
    }
    final icon = switch (kind) {
      SyncKind.synced => Icons.cloud_done_outlined,
      SyncKind.offline => Icons.cloud_off_outlined,
      SyncKind.stale => Icons.warning_amber_rounded,
      SyncKind.failed => Icons.sync_problem_outlined,
      SyncKind.syncing => Icons.sync,
    };
    return Icon(icon, size: AppSizes.icon, color: fg);
  }
}

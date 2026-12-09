import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/clock/clock.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/time/community_time.dart';
import '../../../../core/widgets/gap.dart';
import '../blocs/sync_status_bloc.dart';
import '../blocs/sync_status_event.dart';
import '../blocs/sync_status_state.dart';
import '../sync_presentation.dart';

/// Shared state controller so tapping [SyncPill] toggles [SyncDetailsBanner]
/// open/closed and swiping the banner clears it across any tab page.
class SyncBannerController extends ChangeNotifier {
  bool? _overrideOpen;
  bool? _lastNeedsAttention;

  bool isOpenFor(bool needsAttention) {
    if (_lastNeedsAttention != needsAttention) {
      _lastNeedsAttention = needsAttention;
      _overrideOpen = null;
    }
    return _overrideOpen ?? needsAttention;
  }

  void toggleOrRefresh(
    SyncStatus s,
    SyncPresentation p,
    VoidCallback onRefresh,
  ) {
    if (isOpenFor(p.needsAttention)) {
      _overrideOpen = false;
      notifyListeners();
    } else {
      _overrideOpen = true;
      notifyListeners();
      if (!s.isSyncing) onRefresh();
    }
  }

  void dismiss() {
    if (_overrideOpen == false) return;
    _overrideOpen = false;
    notifyListeners();
  }
}

/// Inline sync details card shown below tab headers when attention is needed
/// (stale/failed) or when the user taps [SyncPill]. Supports tap-again or swipe to clear.
class SyncDetailsBanner extends StatefulWidget {
  const SyncDetailsBanner({
    super.key,
    this.expanded = false,
    this.controller,
    this.onDismissed,
    this.clock = const SystemClock(),
  });

  final bool expanded;
  final SyncBannerController? controller;
  final VoidCallback? onDismissed;
  final Clock clock;

  @override
  State<SyncDetailsBanner> createState() => _SyncDetailsBannerState();
}

class _SyncDetailsBannerState extends State<SyncDetailsBanner> {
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
    SyncStatusBloc? bloc;
    try {
      bloc = context.read<SyncStatusBloc>();
    } catch (_) {
      return const SizedBox.shrink();
    }
    final time = context.read<CommunityTime>();
    final listenable = widget.controller ?? Listenable.merge(const []);

    return ListenableBuilder(
      listenable: listenable,
      builder: (context, _) => BlocBuilder<SyncStatusBloc, SyncStatus>(
        bloc: bloc,
        builder: (context, s) {
          _syncTicker(s.isOnline && s.failure != null && s.nextRetryAt != null);
          final p = SyncPresentation.from(
            s,
            now: widget.clock.now(),
            time: time,
          );
          final ctrl = widget.controller;
          final visible = ctrl != null
              ? ctrl.isOpenFor(p.needsAttention)
              : (p.message != null && (p.needsAttention || widget.expanded));
          if (!visible) return const SizedBox.shrink();

          final c = context.colors;
          final isWarning = p.tone == Tone.warning;
          final bg = isWarning ? c.warningSoft : c.surface;
          final fg = isWarning ? c.warning : context.scheme.onSurface;
          final sub = isWarning ? c.warning : c.muted;

          final heading = switch (p.kind) {
            SyncKind.failed => 'Couldn’t update',
            SyncKind.stale => 'Schedule may be out of date',
            SyncKind.offline => 'Offline',
            SyncKind.syncing => 'Updating',
            SyncKind.synced => 'Up to date',
          };

          final bodyText =
              p.message ??
              (p.kind == SyncKind.syncing
                  ? 'Checking for schedule updates…'
                  : 'Last updated ${p.detail}. Your schedule, calls and alarms are up to date.');

          final card = Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: isWarning ? null : Border.all(color: c.outline),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  heading,
                  style: context.text.titleMedium?.copyWith(color: fg),
                ),
                Gap.xs,
                Text(
                  bodyText,
                  style: context.text.bodyMedium?.copyWith(color: sub),
                ),
                if (p.actionLabel != null) ...[
                  Gap.md,
                  if (p.kind == SyncKind.stale)
                    FilledButton(
                      onPressed: s.isSyncing
                          ? null
                          : () => bloc!.add(const SyncRefreshRequested()),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, AppSizes.pill),
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                        ),
                      ),
                      child: Text(p.actionLabel!),
                    )
                  else
                    FilledButton.tonal(
                      onPressed: s.isSyncing
                          ? null
                          : () => bloc!.add(const SyncRefreshRequested()),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, AppSizes.pill),
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                        ),
                        backgroundColor: c.surface,
                        foregroundColor: context.scheme.onSurface,
                      ),
                      child: Text(p.actionLabel!),
                    ),
                ],
              ],
            ),
          );

          if (ctrl == null && widget.onDismissed == null) return card;

          return Dismissible(
            key: ValueKey('sync-details-${p.kind.name}-${s.lastSyncedAt}'),
            direction: DismissDirection.horizontal,
            onDismissed: (_) {
              ctrl?.dismiss();
              widget.onDismissed?.call();
            },
            child: card,
          );
        },
      ),
    );
  }
}

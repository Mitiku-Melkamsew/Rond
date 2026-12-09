import '../../../core/theme/app_colors.dart';
import '../../../core/time/community_time.dart';
import '../../../core/time/community_time_format.dart';
import '../../../core/time/time_formatter.dart';
import 'blocs/sync_status_state.dart';

enum SyncKind { synced, syncing, offline, stale, failed }

/// What the sync pill and its message strip say. Pure data so it is easy to test.
///
/// Priority: syncing, failed, stale, offline, synced. A stale schedule (older than
/// [staleAfter], or never synced) matters more than being offline, because it can
/// ring the wrong alarm or show the wrong person to call.
class SyncPresentation {
  const SyncPresentation({
    required this.kind,
    required this.title,
    required this.detail,
    required this.tone,
    this.message,
    this.actionLabel,
  });

  /// Longer than this without a sync and the schedule is treated as out of date.
  static const Duration staleAfter = Duration(hours: 12);

  final SyncKind kind;

  /// First line of the pill, e.g. "Updated".
  final String title;

  /// Second line of the pill: the exact last-synced time, or the date after 24 h.
  final String detail;
  final Tone tone;

  /// Full explanation shown in a strip under the header. Null when none is needed.
  final String? message;
  final String? actionLabel;

  bool get needsAttention => kind == SyncKind.stale || kind == SyncKind.failed;

  factory SyncPresentation.from(
    SyncStatus s, {
    required DateTime now,
    required CommunityTime time,
  }) {
    final last = s.lastSyncedAt;
    final when = last == null ? null : _when(last, now, time);

    if (s.isOnline && s.isSyncing) {
      return const SyncPresentation(
        kind: SyncKind.syncing,
        title: 'Updating',
        detail: 'Please wait',
        tone: Tone.primary,
      );
    }
    if (s.isOnline && s.failure != null) {
      final retryAt = s.nextRetryAt;
      String? countdown;
      if (retryAt != null) {
        final secs = retryAt.difference(now).inSeconds.clamp(0, 3599);
        final m = secs ~/ 60;
        final sec = (secs % 60).toString().padLeft(2, '0');
        countdown = '$m:$sec';
      }
      return SyncPresentation(
        kind: SyncKind.failed,
        title: 'Not updated',
        detail: countdown != null ? 'Retry $countdown' : 'Tap to retry',
        tone: Tone.warning,
        message: countdown != null
            ? 'Couldn’t update. Your saved schedule is still here. Trying again in $countdown.'
            : 'Couldn’t update. Your saved schedule is still here.',
        actionLabel: 'Try now',
      );
    }
    final isStale = last == null || now.difference(last) > staleAfter;
    if (isStale) {
      return SyncPresentation(
        kind: SyncKind.stale,
        title: 'Old data',
        detail: when ?? 'Never updated',
        tone: Tone.warning,
        message: when == null
            ? 'Your schedule hasn’t been updated yet. Connect to update so your alarm and call list are right.'
            : 'Schedule may be out of date. Last updated $when. Connect to update so your alarm and call list stay right.',
        actionLabel: 'Update now',
      );
    }
    if (!s.isOnline) {
      return SyncPresentation(
        kind: SyncKind.offline,
        title: 'Offline',
        detail: 'Last $when',
        tone: Tone.neutral,
        message:
            'Offline. Last updated $when. Your schedule, calls and alarms still work.',
      );
    }
    return SyncPresentation(
      kind: SyncKind.synced,
      title: 'Updated',
      detail: when!,
      tone: Tone.success,
    );
  }

  /// Within 24 hours the exact time, after that only the date. Times use the
  /// standard clock so "4:11" is never confused between day and night.
  static String _when(DateTime last, DateTime now, CommunityTime time) {
    final age = now.difference(last);
    if (!age.isNegative && age >= const Duration(hours: 24)) {
      return TimeFormatter.day(time.toLocal(last));
    }
    return time.standardClock(last);
  }
}

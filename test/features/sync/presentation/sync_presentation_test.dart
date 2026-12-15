import 'package:flutter_test/flutter_test.dart';
import 'package:rond/core/result/failure.dart';
import 'package:rond/core/theme/app_colors.dart';
import 'package:rond/core/time/community_time.dart';
import 'package:rond/features/sync/presentation/blocs/sync_status_state.dart';
import 'package:rond/features/sync/presentation/sync_presentation.dart';
import 'package:timezone/data/latest.dart' as tzdata;

void main() {
  setUpAll(tzdata.initializeTimeZones);

  // 10:11 PM in Africa/Nairobi (UTC+3).
  final now = DateTime.utc(2026, 12, 9, 19, 11);
  late CommunityTime time;
  setUp(() => time = TimezoneCommunityTime('Africa/Nairobi'));

  SyncPresentation of(SyncStatus s) =>
      SyncPresentation.from(s, now: now, time: time);

  test('SYN-4 fresh sync shows the exact standard-clock time', () {
    final p = of(
      SyncStatus(lastSyncedAt: now.subtract(const Duration(minutes: 5))),
    );
    expect(p.kind, SyncKind.synced);
    expect(p.detail, '10:06 PM');
    expect(p.tone, Tone.success);
    expect(p.message, isNull);
  });

  test('SYN-4 syncing wins over everything else', () {
    final p = of(
      const SyncStatus(isSyncing: true, failure: OfflineFailure()),
    );
    expect(p.kind, SyncKind.syncing);
  });

  test('SYN-3 a failed sync offers a retry', () {
    final p = of(
      SyncStatus(
        lastSyncedAt: now.subtract(const Duration(hours: 1)),
        failure: const ServerFailure('boom'),
      ),
    );
    expect(p.kind, SyncKind.failed);
    expect(p.actionLabel, 'Try now');
    expect(p.needsAttention, isTrue);
  });

  test('SYN-4 offline but recent is calm and keeps the last time', () {
    final p = of(
      SyncStatus(
        lastSyncedAt: now.subtract(const Duration(hours: 2)),
        isOnline: false,
      ),
    );
    expect(p.kind, SyncKind.offline);
    expect(p.detail, 'Last 8:11 PM');
    expect(p.needsAttention, isFalse);
    expect(p.message, contains('still work'));
  });

  test('SYN-4 offline for more than 12 hours becomes stale', () {
    final p = of(
      SyncStatus(
        lastSyncedAt: now.subtract(const Duration(hours: 13)),
        isOnline: false,
      ),
    );
    expect(p.kind, SyncKind.stale);
    expect(p.actionLabel, 'Update now');
    expect(p.tone, Tone.warning);
  });

  test('SYN-4 never synced counts as stale', () {
    final p = of(const SyncStatus(isOnline: false));
    expect(p.kind, SyncKind.stale);
    expect(p.detail, 'Never updated');
  });

  test('SYN-4 after 24 hours the detail is a date, not a time', () {
    final p = of(
      SyncStatus(
        lastSyncedAt: now.subtract(const Duration(hours: 30)),
        isOnline: false,
      ),
    );
    expect(p.detail, 'Tue 8 Dec');
  });
}

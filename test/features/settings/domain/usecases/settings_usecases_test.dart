import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rond/core/result/failure.dart';
import 'package:rond/core/result/result.dart';
import 'package:rond/features/settings/domain/repositories/settings_repository.dart';
import 'package:rond/features/settings/domain/usecases/set_time_zone.dart';
import 'package:rond/features/settings/domain/usecases/watch_time_zone.dart';
import 'package:rond/features/sync/domain/repositories/sync_repository.dart';
import 'package:rond/features/sync/domain/usecases/sync_snapshot.dart';
import 'package:rond/features/sync/domain/usecases/watch_last_synced.dart';

class _MockSettings extends Mock implements SettingsRepository {}

class _MockSync extends Mock implements SyncSnapshot {}

class _MockSyncRepo extends Mock implements SyncRepository {}

void main() {
  test('A-1, SYN-4 WatchLastSynced, WatchTimeZone, and SetTimeZone', () async {
    final repo = _MockSettings();
    final syncRepo = _MockSyncRepo();
    final sync = _MockSync();
    when(() => sync()).thenAnswer((_) async => Ok(DateTime.utc(2026, 11, 25)));
    when(
      () => syncRepo.watchLastSynced(),
    ).thenAnswer((_) => Stream.value(DateTime.utc(2026, 11, 25)));
    when(
      () => repo.watchTimeZone(),
    ).thenAnswer((_) => Stream.value('Africa/Nairobi'));

    expect(await WatchLastSynced(syncRepo)().first, DateTime.utc(2026, 11, 25));
    expect(await WatchTimeZone(repo)().first, 'Africa/Nairobi');

    final setTz = SetTimeZone(repo, sync, (z) => z == 'Africa/Nairobi');
    expect(
      (await setTz('Invalid/Zone') as Err<void>).failure,
      isA<ValidationFailure>(),
    );
    when(
      () => repo.setTimeZone('Africa/Nairobi'),
    ).thenAnswer((_) async => const Ok<void>(null));
    expect(await setTz(' Africa/Nairobi '), isA<Ok<void>>());
    verify(() => sync()).called(1);
  });
}

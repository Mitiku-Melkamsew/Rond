import '../../../../core/result/result.dart';
import 'sync_snapshot.dart';

/// After a successful write, download a fresh snapshot so every screen shows the saved state (SYN-5).
/// A failing sync does not fail the write.
Future<Result<void>> resyncAfter(
  SyncSnapshot sync,
  Result<void> written,
) async {
  if (written is Err<void>) return written;
  await sync();
  return const Ok<void>(null);
}

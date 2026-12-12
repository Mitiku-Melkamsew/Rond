import 'dart:async';

import '../../../../core/result/result.dart';
import 'sync_snapshot.dart';

/// After a successful write, download a fresh snapshot so every screen shows the saved state (SYN-5).
/// A failing sync does not fail the write.
Future<Result<void>> resyncAfter(
  SyncSnapshot sync,
  Result<void> written,
) async {
  if (written is Err<void>) return written;
  // The write has already committed. Downloading/replacing the whole snapshot
  // is much slower, so do not keep the user waiting behind it. The sync
  // repository deduplicates requests and leaves the old snapshot usable.
  unawaited(sync());
  return const Ok<void>(null);
}

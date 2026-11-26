import '../result/failure.dart';
import '../result/result.dart';
import 'error_mapper.dart';

/// Runs a backend write and returns a Result.
/// When [expectRows] is true, an update/delete that touched nothing means the server's
/// row-level security refused it, so we report Unauthorized instead of a silent success.
Future<Result<void>> guardedWrite(
  Future<dynamic> Function() op, {
  bool expectRows = false,
}) async {
  try {
    final res = await op();
    if (expectRows && res is List && res.isEmpty) {
      return const Err<void>(UnauthorizedFailure());
    }
    return const Ok<void>(null);
  } catch (e) {
    return Err<void>(mapError(e));
  }
}

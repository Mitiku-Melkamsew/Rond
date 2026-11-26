import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../result/failure.dart';
import '../result/result.dart';

String failureText(Failure f) => switch (f) {
  OfflineFailure() => AppStrings.connectToEdit,
  UnauthorizedFailure() => 'You are not allowed to do this.',
  _ => f.message,
};

/// Runs a write, shows the failure as a snackbar, and returns true on success.
Future<bool> runAction(
  BuildContext context,
  Future<Result<void>> Function() action, {
  String? success,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final result = await action();
  if (result is Err<void>) {
    messenger.showSnackBar(
      SnackBar(content: Text(failureText(result.failure))),
    );
    return false;
  }
  if (success != null) messenger.showSnackBar(SnackBar(content: Text(success)));
  return true;
}

import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../result/failure.dart';

/// Used by data layers only: turns SDK exceptions into typed Failures.
Failure mapError(Object e) {
  if (e is SocketException || e is TimeoutException) {
    return const OfflineFailure();
  }
  if (e is AuthException) {
    final m = e.message.toLowerCase();
    if (m.contains('socket') ||
        m.contains('failed host lookup') ||
        m.contains('network')) {
      return const OfflineFailure();
    }
    return UnauthorizedFailure(e.message);
  }
  if (e is PostgrestException) {
    return e.code == '42501'
        ? UnauthorizedFailure(e.message)
        : ServerFailure(e.message);
  }
  final text = e.toString();
  if (text.contains('SocketException') ||
      text.contains('Failed host lookup') ||
      text.contains('ClientException')) {
    return const OfflineFailure();
  }
  return UnknownFailure(text);
}

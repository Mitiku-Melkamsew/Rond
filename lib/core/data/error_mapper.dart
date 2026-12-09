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
    return _mapAuthError(e);
  }
  if (e is FunctionException) {
    final d = e.details;
    final msg = d is Map ? d['error'] as String? : null;
    if (e.status == 401 || e.status == 403) {
      return UnauthorizedFailure(msg ?? 'Not allowed');
    }
    if (e.status == 409 || e.status == 422) {
      return ValidationFailure(msg ?? 'Invalid input');
    }
    return ServerFailure(msg ?? e.reasonPhrase ?? 'Request failed');
  }
  if (e is PostgrestException) {
    return e.code == '42501'
        ? UnauthorizedFailure(e.message)
        : ServerFailure(e.message);
  }
  final raw = e.toString();
  if (_looksOffline(raw.toLowerCase())) {
    return const OfflineFailure();
  }
  return UnknownFailure(raw);
}

bool _looksOffline(String lowerMessage) =>
    lowerMessage.contains('socket') ||
    lowerMessage.contains('failed host lookup') ||
    lowerMessage.contains('network') ||
    lowerMessage.contains('connection refused') ||
    lowerMessage.contains('connection reset') ||
    lowerMessage.contains('timed out') ||
    lowerMessage.contains('clientexception') ||
    lowerMessage.contains('handshake');

Failure _mapAuthError(AuthException e) {
  final m = e.message.toLowerCase();
  final code = e.code?.toLowerCase();
  if (e is AuthWeakPasswordException || code == 'weak_password') {
    return ValidationFailure(e.message);
  }
  if (code == 'same_password' ||
      m.contains('different from the old password')) {
    return const ValidationFailure(
      'New password must differ from your current password.',
    );
  }
  if (e is AuthRetryableFetchException) {
    if (m.contains('no host specified') ||
        m.contains('invalid argument') ||
        m.contains('invalid uri')) {
      return const ServerFailure(
        'Server URL (SUPABASE_URL) is missing. Run with --dart-define-from-file=.env.',
      );
    }
    if (e.statusCode != null) {
      return ServerFailure(
        'Authentication server error (${e.statusCode}). Try again.',
      );
    }
    return const OfflineFailure();
  }
  if (e is AuthUnknownException) {
    return ServerFailure(e.message);
  }
  if (_looksOffline(m)) {
    return const OfflineFailure();
  }
  if (code == 'email_not_confirmed' ||
      code == 'phone_not_confirmed' ||
      m.contains('not confirmed')) {
    return const ServerFailure(
      'Account is not confirmed in Supabase Auth. Enable Auto Confirm User.',
    );
  }
  if (code == 'user_banned' || m.contains('banned')) {
    return const ServerFailure('This account is disabled. Contact your admin.');
  }
  if (e.statusCode == '429' ||
      code == 'over_request_rate_limit' ||
      m.contains('rate limit')) {
    return const ServerFailure(
      'Too many login attempts. Wait a moment and try again.',
    );
  }
  if (m.contains('invalid api key') ||
      m.contains('no api key') ||
      code == 'no_authorization') {
    return ServerFailure('Invalid or missing Supabase API key (${e.message}).');
  }
  if (code == 'invalid_credentials' ||
      code == 'invalid_grant' ||
      m.contains('invalid login') ||
      m.contains('invalid credentials') ||
      m.contains('wrong password')) {
    return UnauthorizedFailure(e.message);
  }
  return ServerFailure(e.message);
}

import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rond/core/data/error_mapper.dart';
import 'package:rond/core/data/write_helpers.dart';
import 'package:rond/core/result/failure.dart';
import 'package:rond/core/result/result.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  group('mapError & guardedWrite', () {
    test('NFR-OFF-1 maps network and timeout errors to OfflineFailure', () {
      expect(mapError(const SocketException('down')), isA<OfflineFailure>());
      expect(mapError(TimeoutException('slow')), isA<OfflineFailure>());
      expect(mapError('Failed host lookup: x'), isA<OfflineFailure>());
      expect(
        mapError(const AuthException('Socket failure')),
        isA<OfflineFailure>(),
      );
    });

    test(
      'NFR-MNT-1 maps auth, function, postgrest, and unknown exceptions',
      () {
        expect(
          mapError(const AuthException('Invalid login')),
          isA<UnauthorizedFailure>(),
        );
        expect(
          mapError(
            AuthApiException(
              'Invalid login credentials',
              statusCode: '400',
              code: 'invalid_credentials',
            ),
          ),
          isA<UnauthorizedFailure>(),
        );
        expect(
          mapError(
            const AuthException('Invalid credentials', code: 'invalid_grant'),
          ),
          isA<UnauthorizedFailure>(),
        );
        expect(
          mapError(
            AuthRetryableFetchException(message: 'ClientException: reset'),
          ),
          isA<OfflineFailure>(),
        );
        final missingUrl = mapError(
          AuthRetryableFetchException(
            message:
                'Invalid argument(s): No host specified in URI /auth/v1/token',
          ),
        );
        expect(missingUrl, isA<ServerFailure>());
        expect(missingUrl.message, contains('SUPABASE_URL'));

        expect(
          mapError(
            AuthRetryableFetchException(
              message: 'Bad Gateway',
              statusCode: '502',
            ),
          ),
          isA<ServerFailure>(),
        );
        expect(
          mapError(
            AuthUnknownException(
              message: 'Failed to decode error response',
              originalError: StateError('html'),
            ),
          ),
          isA<ServerFailure>(),
        );
        expect(
          mapError(
            AuthApiException(
              'Email not confirmed',
              statusCode: '400',
              code: 'email_not_confirmed',
            ),
          ),
          isA<ServerFailure>(),
        );
        expect(
          mapError(AuthApiException('Invalid API key', statusCode: '401')),
          isA<ServerFailure>(),
        );
        expect(
          mapError(
            AuthApiException(
              'Too many requests',
              statusCode: '429',
              code: 'over_request_rate_limit',
            ),
          ),
          isA<ServerFailure>(),
        );
        expect(
          mapError(
            AuthApiException(
              'User is banned',
              statusCode: '403',
              code: 'user_banned',
            ),
          ),
          isA<ServerFailure>(),
        );
        expect(
          mapError(
            AuthWeakPasswordException(
              message: 'Password is too weak',
              statusCode: '422',
              reasons: const ['length'],
            ),
          ),
          isA<ValidationFailure>(),
        );
        expect(
          mapError(
            const FunctionException(
              status: 403,
              details: {'error': 'Forbidden'},
            ),
          ),
          isA<UnauthorizedFailure>(),
        );
        expect(
          mapError(
            const FunctionException(
              status: 400,
              details: {'error': 'Bad phone'},
            ),
          ),
          isA<ServerFailure>(),
        );
        expect(
          mapError(const PostgrestException(message: 'denied', code: '42501')),
          isA<UnauthorizedFailure>(),
        );
        expect(
          mapError(
            const PostgrestException(message: 'constraint', code: '23505'),
          ),
          isA<ServerFailure>(),
        );
        expect(mapError(StateError('boom')), isA<UnknownFailure>());
      },
    );

    test(
      'NFR-SEC-1 guardedWrite turns empty result with expectRows into UnauthorizedFailure',
      () async {
        final denied = await guardedWrite(
          () async => <dynamic>[],
          expectRows: true,
        );
        expect(denied, isA<Err<void>>());
        expect((denied as Err<void>).failure, isA<UnauthorizedFailure>());

        final ok = await guardedWrite(
          () async => [
            {'id': '1'},
          ],
          expectRows: true,
        );
        expect(ok, isA<Ok<void>>());

        final failed = await guardedWrite(
          () async => throw const SocketException('offline'),
        );
        expect((failed as Err<void>).failure, isA<OfflineFailure>());
      },
    );
  });
}

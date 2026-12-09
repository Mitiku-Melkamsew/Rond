import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rond/core/clock/clock.dart';
import 'package:rond/core/result/failure.dart';
import 'package:rond/core/result/result.dart';
import 'package:rond/features/auth/data/models/phone_email.dart';
import 'package:rond/features/auth/domain/entities/current_user.dart';
import 'package:rond/features/auth/domain/repositories/auth_repository.dart';
import 'package:rond/features/auth/domain/usecases/change_password.dart';
import 'package:rond/features/auth/domain/usecases/sign_in.dart';
import 'package:rond/features/auth/domain/usecases/sign_out.dart';
import 'package:rond/features/auth/domain/usecases/watch_current_user.dart';

class _MockAuth extends Mock implements AuthRepository {}

void main() {
  test('AUTH-1 phoneToEmail strips formatting to digits@rond.local', () {
    expect(phoneToEmail('+251 911-000-001'), '251911000001@rond.local');
  });

  test('AUTH-1..6 Auth usecases and SystemClock', () async {
    final repo = _MockAuth();
    const user = CurrentUser(
      id: 'u1',
      name: 'Dan',
      phone: '0911',
      isGeneralAdmin: false,
      coordinatorPlaceIds: {},
    );

    when(
      () => repo.signIn(phone: '0911', password: 'secret'),
    ).thenAnswer((_) async => const Ok<void>(null));
    expect(
      await SignIn(repo)(phone: '0911', password: 'secret'),
      isA<Ok<void>>(),
    );

    when(() => repo.watchCurrentUser()).thenAnswer((_) => Stream.value(user));
    expect(await WatchCurrentUser(repo)().first, user);
    expect(user.props, hasLength(10));

    when(() => repo.signOut()).thenAnswer((_) async {});
    await SignOut(repo)();
    verify(() => repo.signOut()).called(1);

    expect(const SystemClock().now().isUtc, isTrue);
  });

  test(
    'AUTH-4 ChangePassword validates minimum length of 6 characters',
    () async {
      final repo = _MockAuth();
      final change = ChangePassword(repo);

      expect(
        (await change('12345') as Err<void>).failure,
        isA<ValidationFailure>(),
      );
      when(
        () => repo.changePassword('secret1'),
      ).thenAnswer((_) async => const Ok<void>(null));
      expect(await change('secret1'), isA<Ok<void>>());
    },
  );
}

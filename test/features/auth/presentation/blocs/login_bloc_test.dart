import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rond/core/l10n/app_strings.dart';
import 'package:rond/core/result/failure.dart';
import 'package:rond/core/result/result.dart';
import 'package:rond/features/auth/domain/usecases/sign_in.dart';
import 'package:rond/features/auth/domain/usecases/sign_out.dart';
import 'package:rond/features/auth/presentation/blocs/login_bloc.dart';
import 'package:rond/features/auth/presentation/blocs/login_event.dart';
import 'package:rond/features/auth/presentation/blocs/login_state.dart';
import 'package:rond/features/sync/domain/usecases/sync_snapshot.dart';

class _MockSignIn extends Mock implements SignIn {}

class _MockSync extends Mock implements SyncSnapshot {}

class _MockSignOut extends Mock implements SignOut {}

void main() {
  late _MockSignIn signIn;
  late _MockSync sync;
  late _MockSignOut signOut;

  setUp(() {
    signIn = _MockSignIn();
    sync = _MockSync();
    signOut = _MockSignOut();
    when(() => signOut()).thenAnswer((_) async {});
  });

  blocTest<LoginBloc, LoginState>(
    'AUTH-1 empty input emits wrongCredentials without calling backend',
    build: () => LoginBloc(signIn, sync, signOut),
    act: (b) => b.add(const LoginSubmitted(phone: ' ', password: '')),
    expect: () => [const LoginState(error: AppStrings.wrongCredentials)],
  );

  blocTest<LoginBloc, LoginState>(
    'AUTH-2 signs out partial auth session when initial snapshot sync fails',
    build: () {
      when(
        () => signIn(phone: '0911000001', password: 'secret'),
      ).thenAnswer((_) async => const Ok<void>(null));
      when(
        () => sync(),
      ).thenAnswer((_) async => const Err<DateTime>(UnauthorizedFailure()));
      return LoginBloc(signIn, sync, signOut);
    },
    act: (b) =>
        b.add(const LoginSubmitted(phone: '0911000001', password: 'secret')),
    expect: () => [
      const LoginState(submitting: true),
      const LoginState(
        error:
            'Your account is inactive or has no profile. Contact your admin.',
      ),
    ],
    verify: (_) => verify(() => signOut()).called(1),
  );

  blocTest<LoginBloc, LoginState>(
    'AUTH-1 offline signIn reports needOnlineFirstLogin',
    build: () {
      when(
        () => signIn(phone: '0911000001', password: 'secret'),
      ).thenAnswer((_) async => const Err<void>(OfflineFailure()));
      return LoginBloc(signIn, sync, signOut);
    },
    act: (b) =>
        b.add(const LoginSubmitted(phone: '0911000001', password: 'secret')),
    expect: () => [
      const LoginState(submitting: true),
      const LoginState(error: AppStrings.needOnlineFirstLogin),
    ],
  );

  blocTest<LoginBloc, LoginState>(
    'AUTH-1 unauthorized signIn reports wrongCredentials while ServerFailure keeps detail, and success clears state',
    build: () {
      when(
        () => signIn(phone: '0911000001', password: 'bad'),
      ).thenAnswer((_) async => const Err<void>(UnauthorizedFailure()));
      when(() => signIn(phone: '0911000001', password: 'good')).thenAnswer(
        (_) async => const Err<void>(
          ServerFailure('Account is not confirmed in Supabase Auth.'),
        ),
      );
      when(
        () => signIn(phone: '0911000001', password: 'okpass'),
      ).thenAnswer((_) async => const Ok<void>(null));
      when(
        () => sync(),
      ).thenAnswer((_) async => Ok(DateTime.utc(2026, 11, 26)));
      return LoginBloc(signIn, sync, signOut);
    },
    act: (b) async {
      b.add(const LoginSubmitted(phone: '0911000001', password: 'bad'));
      await Future<void>.delayed(Duration.zero);
      b.add(const LoginSubmitted(phone: '0911000001', password: 'good'));
      await Future<void>.delayed(Duration.zero);
      b.add(const LoginSubmitted(phone: '0911000001', password: 'okpass'));
    },
    expect: () => [
      const LoginState(submitting: true),
      const LoginState(error: AppStrings.wrongCredentials),
      const LoginState(submitting: true),
      const LoginState(error: 'Account is not confirmed in Supabase Auth.'),
      const LoginState(submitting: true),
      const LoginState(),
    ],
  );
}

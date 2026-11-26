import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rond/features/auth/domain/entities/current_user.dart';
import 'package:rond/features/auth/domain/usecases/sign_out.dart';
import 'package:rond/features/auth/domain/usecases/watch_current_user.dart';
import 'package:rond/features/auth/presentation/blocs/auth_bloc.dart';
import 'package:rond/features/auth/presentation/blocs/auth_event.dart';
import 'package:rond/features/auth/presentation/blocs/auth_state.dart';

class _MockWatchUser extends Mock implements WatchCurrentUser {}

class _MockSignOut extends Mock implements SignOut {}

void main() {
  const user = CurrentUser(
    id: 'u1',
    name: 'Dan',
    phone: '0911',
    isGeneralAdmin: false,
    coordinatorPlaceIds: {},
  );

  late _MockWatchUser watchUser;
  late _MockSignOut signOut;
  late StreamController<CurrentUser?> ctrl;

  setUp(() {
    watchUser = _MockWatchUser();
    signOut = _MockSignOut();
    ctrl = StreamController<CurrentUser?>.broadcast();
    when(() => watchUser()).thenAnswer((_) => ctrl.stream);
    when(() => signOut()).thenAnswer((_) async {});
  });

  tearDown(() => ctrl.close());

  blocTest<AuthBloc, AuthState>(
    'AUTH-2, AUTH-6 emits Authenticated then Unauthenticated and handles AuthLogoutRequested',
    build: () => AuthBloc(watchUser, signOut),
    act: (b) async {
      await Future<void>.delayed(Duration.zero);
      ctrl.add(user);
      await Future<void>.delayed(Duration.zero);
      b.add(const AuthLogoutRequested());
      await Future<void>.delayed(Duration.zero);
      ctrl.add(null);
    },
    expect: () => [const Authenticated(user), const Unauthenticated()],
    verify: (_) => verify(() => signOut()).called(1),
  );
}

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rond/core/result/failure.dart';
import 'package:rond/core/result/result.dart';
import 'package:rond/features/alarms/domain/entities/account_data.dart';
import 'package:rond/features/alarms/domain/entities/alarm_settings_data.dart';
import 'package:rond/features/alarms/domain/usecases/save_alarm_settings.dart';
import 'package:rond/features/alarms/domain/usecases/watch_account.dart';
import 'package:rond/features/auth/domain/entities/current_user.dart';
import 'package:rond/features/auth/domain/usecases/change_password.dart';
import 'package:rond/features/auth/presentation/blocs/account_bloc.dart';
import 'package:rond/features/auth/presentation/blocs/account_event.dart';
import 'package:rond/features/auth/presentation/blocs/account_state.dart';

class _MockWatchAccount extends Mock implements WatchAccount {}

class _MockSaveAlarm extends Mock implements SaveAlarmSettings {}

class _MockChangePw extends Mock implements ChangePassword {}

void main() {
  setUpAll(() => registerFallbackValue(const AlarmSettingsData()));

  const user = CurrentUser(
    id: 'u1',
    name: 'Dan',
    phone: '0911',
    isGeneralAdmin: false,
    coordinatorPlaceIds: {},
  );
  const data = AccountData(user, AlarmSettingsData());

  late _MockWatchAccount watch;
  late _MockSaveAlarm save;
  late _MockChangePw changePw;

  setUp(() {
    watch = _MockWatchAccount();
    save = _MockSaveAlarm();
    changePw = _MockChangePw();
    when(() => watch()).thenAnswer((_) => Stream.value(data));
    when(() => save(any())).thenAnswer((_) async {});
  });

  blocTest<AccountBloc, AccountState>(
    'AccountBloc updates alarm settings and reports password change success & error',
    build: () {
      when(
        () => changePw('ok1234'),
      ).thenAnswer((_) async => const Ok<void>(null));
      when(() => changePw('bad')).thenAnswer(
        (_) async => const Err<void>(ValidationFailure('Too short')),
      );
      return AccountBloc(watch, save, changePw);
    },
    act: (b) async {
      b.add(const AccountStarted());
      await Future<void>.delayed(Duration.zero);
      b.add(const AccountAlarmsToggled(false));
      b.add(const AccountLeadMinutesChanged(5));
      b.add(const AccountPasswordSubmitted('ok1234'));
      await Future<void>.delayed(Duration.zero);
      b.add(const AccountFeedbackCleared());
      b.add(const AccountPasswordSubmitted('bad'));
    },
    verify: (_) {
      verify(() => save(const AlarmSettingsData(enabled: false))).called(1);
      verify(() => save(const AlarmSettingsData(leadMinutes: 5))).called(1);
    },
    expect: () => [
      const AccountState(loading: false, data: data),
      const AccountState(loading: false, data: data, busy: true),
      const AccountState(
        loading: false,
        data: data,
        feedback: 'Password changed',
        saved: true,
      ),
      const AccountState(loading: false, data: data),
      const AccountState(loading: false, data: data, busy: true),
      const AccountState(
        loading: false,
        data: data,
        feedback: 'Too short',
        fieldError: 'Too short',
        isError: true,
      ),
    ],
  );
}

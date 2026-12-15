import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rond/features/alarms/domain/entities/alarm_permission_status.dart';
import 'package:rond/features/alarms/domain/entities/alarm_settings_data.dart';
import 'package:rond/features/alarms/domain/repositories/alarm_permissions.dart';
import 'package:rond/features/alarms/domain/usecases/save_alarm_settings.dart';
import 'package:rond/features/alarms/domain/usecases/schedule_test_alarm.dart';
import 'package:rond/features/alarms/domain/usecases/toggle_shift_alarm.dart';
import 'package:rond/features/alarms/domain/usecases/watch_alarm_settings.dart';
import 'package:rond/features/alarms/domain/usecases/watch_my_shifts.dart';
import 'package:rond/features/alarms/presentation/blocs/alarm_guide_bloc.dart';
import 'package:rond/features/alarms/presentation/blocs/alarm_guide_event.dart';
import 'package:rond/features/alarms/presentation/blocs/my_shifts_bloc.dart';
import 'package:rond/features/alarms/presentation/blocs/my_shifts_event.dart';

class _MockWatchMyShifts extends Mock implements WatchMyShifts {}

class _MockWatchAlarmSettings extends Mock implements WatchAlarmSettings {}

class _MockSaveAlarmSettings extends Mock implements SaveAlarmSettings {}

class _MockToggleShiftAlarm extends Mock implements ToggleShiftAlarm {}

class _MockAlarmPermissions extends Mock implements AlarmPermissions {}

class _MockScheduleTestAlarm extends Mock implements ScheduleTestAlarm {}

void main() {
  setUpAll(() {
    registerFallbackValue(const AlarmSettingsData());
  });

  test(
    'MYS-1 MyShiftsBloc & MyShiftsEvent cover lead minutes, toggles, and props',
    () async {
      final watchShifts = _MockWatchMyShifts();
      final watchSettings = _MockWatchAlarmSettings();
      final save = _MockSaveAlarmSettings();
      final toggle = _MockToggleShiftAlarm();

      when(() => watchShifts()).thenAnswer((_) => Stream.value(const []));
      when(
        () => watchSettings(),
      ).thenAnswer((_) => Stream.value(const AlarmSettingsData()));
      when(() => save(any())).thenAnswer((_) async {});
      when(() => toggle(any(), on: any(named: 'on'))).thenAnswer((_) async {});

      expect(const MyShiftsStarted().props, isEmpty);
      expect(const MyShiftsGlobalToggled(false).props, [false]);
      expect(const MyShiftsLeadMinutesChanged(5).props, [5]);
      expect(const MyShiftsShiftAlarmToggled(shiftId: 's1', on: false).props, [
        's1',
        false,
      ]);

      final bloc = MyShiftsBloc(watchShifts, watchSettings, save, toggle)
        ..add(const MyShiftsStarted());
      await Future<void>.delayed(Duration.zero);

      bloc
        ..add(const MyShiftsLeadMinutesChanged(5))
        ..add(const MyShiftsGlobalToggled(false))
        ..add(const MyShiftsShiftAlarmToggled(shiftId: 's1', on: false));
      await Future<void>.delayed(Duration.zero);

      verify(() => save(const AlarmSettingsData(leadMinutes: 5))).called(1);
      verify(() => save(const AlarmSettingsData(enabled: false))).called(1);
      verify(() => toggle('s1', on: false)).called(1);
      await bloc.close();
    },
  );

  test(
    'ALM-4 AlarmGuideBloc & AlarmGuideEvent cover refresh, permissions, test, and feedback clear',
    () async {
      final perms = _MockAlarmPermissions();
      final testAlarm = _MockScheduleTestAlarm();

      when(() => perms.checkStatus()).thenAnswer(
        (_) async => const AlarmPermissionStatus(
          exactAlarm: true,
          notifications: true,
          batteryUnrestricted: false,
        ),
      );
      when(() => perms.requestExactAlarm()).thenAnswer((_) async {});
      when(() => perms.requestNotifications()).thenAnswer((_) async {});
      when(() => perms.openBatterySettings()).thenAnswer((_) async {});
      when(() => perms.confirmAutostart()).thenAnswer((_) async {});
      when(() => perms.ensureForTest()).thenAnswer((_) async {});
      when(() => testAlarm()).thenAnswer((_) async {});

      expect(const AlarmGuideRefreshed().props, isEmpty);
      expect(const AlarmGuideExactAlarmRequested().props, isEmpty);
      expect(const AlarmGuideNotificationsRequested().props, isEmpty);
      expect(const AlarmGuideBatterySettingsRequested().props, isEmpty);
      expect(const AlarmGuideAutostartConfirmed().props, isEmpty);
      expect(const AlarmGuideTestAlarmScheduled().props, isEmpty);
      expect(const AlarmGuideFeedbackCleared().props, isEmpty);

      final bloc = AlarmGuideBloc(perms, testAlarm)
        ..add(const AlarmGuideRefreshed());
      await Future<void>.delayed(Duration.zero);
      bloc
        ..add(const AlarmGuideExactAlarmRequested())
        ..add(const AlarmGuideNotificationsRequested())
        ..add(const AlarmGuideBatterySettingsRequested())
        ..add(const AlarmGuideAutostartConfirmed())
        ..add(const AlarmGuideTestAlarmScheduled());
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.feedback, isNotNull);

      bloc.add(const AlarmGuideFeedbackCleared());
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.feedback, isNull);
      await bloc.close();
    },
  );
}

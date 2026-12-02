import '../../../../core/clock/clock.dart';
import '../../../../core/time/community_time.dart';
import '../../../../core/time/time_formatter.dart';
import '../../../auth/domain/repositories/auth_repository.dart';
import '../../../places/domain/repositories/places_repository.dart';
import '../../../schedule/domain/repositories/schedule_repository.dart';
import '../entities/alarm_planner.dart';
import '../entities/offline_alarm_override.dart';
import '../repositories/alarm_scheduler.dart';
import '../repositories/alarm_settings_repository.dart';

/// ALM-3: cancel everything and schedule again from the local snapshot + offline overrides.
class RescheduleAlarms {
  RescheduleAlarms(
    this._auth,
    this._schedule,
    this._places,
    this._settings,
    this._planner,
    this._scheduler,
    this._clock,
    this._time, {
    bool syncFormatterFromSettings = false,
  }) : _syncFormatterFromSettings = syncFormatterFromSettings;

  final AuthRepository _auth;
  final ScheduleRepository _schedule;
  final PlacesRepository _places;
  final AlarmSettingsRepository _settings;
  final AlarmPlanner _planner;
  final AlarmScheduler _scheduler;
  final Clock _clock;
  final CommunityTime _time;
  final bool _syncFormatterFromSettings;

  Future<void> call() async {
    await _scheduler.cancelAll();
    final me = await _auth.watchCurrentUser().first;
    if (me == null || !me.hasSmartphone) return;
    final settings = await _settings.watch().first;
    if (_syncFormatterFromSettings) {
      TimeFormatter.configure(
        ethiopianClock: settings.useEthiopianClock,
        ethiopianCalendar: settings.useEthiopianCalendar,
      );
    }
    if (!settings.enabled) return;
    final shifts = await _schedule.watchShifts().first;
    final overrides = await _settings.watchOverrides().firstWhere(
      (_) => true,
      orElse: () => const <OfflineAlarmOverride>[],
    );
    final places = {
      for (final p in await _places.watchPlaces().first) p.id: p.displayName,
    };
    final planned = _planner.plan(
      userId: me.id,
      shifts: shifts,
      now: _clock.now(),
      lead: Duration(minutes: settings.leadMinutes),
      horizon: const Duration(days: 7),
      disabledShiftIds: settings.disabledShiftIds,
      hasSmartphone: me.hasSmartphone,
      overrides: overrides,
      describeOverride: (o) => o.end == null
          ? '${o.placeName} · ${TimeFormatter.time(_time.toLocal(o.start))}'
          : '${o.placeName} · ${TimeFormatter.range(_time.toLocal(o.start), _time.toLocal(o.end!))}',
      describe: (s) =>
          '${places[s.placeId] ?? ''} · ${TimeFormatter.range(_time.toLocal(s.start), _time.toLocal(s.end))}',
    );
    await _scheduler.scheduleAll(planned);
  }
}

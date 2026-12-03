import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../../core/data/app_database.dart';
import '../../../../core/theme/app_theme_preference.dart';
import '../../domain/entities/alarm_settings_data.dart';
import '../../domain/entities/offline_alarm_override.dart';

abstract final class AlarmSettingsModel {
  static AlarmSettingsData fromRow(AlarmSettingsRow? r) => r == null
      ? const AlarmSettingsData()
      : AlarmSettingsData(
          enabled: r.enabled,
          leadMinutes: r.leadMinutes,
          disabledShiftIds: {
            ...(jsonDecode(r.disabledShiftIds) as List).cast<String>(),
          },
          useEthiopianClock: r.useEthiopianClock,
          useEthiopianCalendar: r.useEthiopianCalendar,
          themeMode: AppThemePreference.fromName(r.themeMode),
        );

  static AlarmSettingsCompanion toCompanion(AlarmSettingsData d) =>
      AlarmSettingsCompanion.insert(
        id: const Value(1),
        enabled: Value(d.enabled),
        leadMinutes: Value(d.leadMinutes),
        disabledShiftIds: Value(jsonEncode(d.disabledShiftIds.toList())),
        useEthiopianClock: Value(d.useEthiopianClock),
        useEthiopianCalendar: Value(d.useEthiopianCalendar),
        themeMode: Value(d.themeMode.name),
      );
}

abstract final class OfflineAlarmOverrideModel {
  static OfflineAlarmOverride fromRow(OfflineAlarmOverrideRow r) =>
      OfflineAlarmOverride(
        id: r.id,
        shiftId: r.shiftId,
        placeName: r.placeName,
        start: r.startAt.toUtc(),
        end: r.endAt?.toUtc(),
        clearOnSync: r.clearOnSync,
      );

  static OfflineAlarmOverridesCompanion toCompanion(OfflineAlarmOverride o) =>
      OfflineAlarmOverridesCompanion.insert(
        id: o.id,
        shiftId: Value(o.shiftId),
        placeName: o.placeName,
        startAt: o.start.toUtc(),
        endAt: Value(o.end?.toUtc()),
        clearOnSync: Value(o.clearOnSync),
      );
}

import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../../core/data/app_database.dart';
import '../../../../core/theme/app_theme_preference.dart';
import '../../domain/entities/alarm_settings_data.dart';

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
          snoozeMinutes: r.snoozeMinutes,
          ringtoneKey: r.ringtoneKey,
          ringtoneName: r.ringtoneName,
          ringtoneUri: r.ringtoneUri,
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
        snoozeMinutes: Value(d.snoozeMinutes),
        ringtoneKey: Value(d.ringtoneKey),
        ringtoneName: Value(d.ringtoneName),
        ringtoneUri: Value(d.ringtoneUri),
      );
}

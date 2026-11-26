import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../../core/data/app_database.dart';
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
        );

  static AlarmSettingsCompanion toCompanion(AlarmSettingsData d) =>
      AlarmSettingsCompanion.insert(
        id: const Value(1),
        enabled: Value(d.enabled),
        leadMinutes: Value(d.leadMinutes),
        disabledShiftIds: Value(jsonEncode(d.disabledShiftIds.toList())),
      );
}

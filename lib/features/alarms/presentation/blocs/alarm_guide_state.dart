import 'package:equatable/equatable.dart';

import '../../domain/entities/alarm_permission_status.dart';
import '../../domain/entities/alarm_settings_data.dart';

class AlarmGuideState extends Equatable {
  const AlarmGuideState({
    this.status = const AlarmPermissionStatus(),
    this.feedback,
    this.settings = const AlarmSettingsData(),
    this.previewingKey,
  });

  final AlarmPermissionStatus status;
  final String? feedback;
  final AlarmSettingsData settings;
  final String? previewingKey;

  AlarmGuideState copyWith({
    AlarmPermissionStatus? status,
    String? feedback,
    bool clearFeedback = false,
    AlarmSettingsData? settings,
    String? previewingKey,
    bool clearPreview = false,
  }) => AlarmGuideState(
    status: status ?? this.status,
    feedback: clearFeedback ? null : (feedback ?? this.feedback),
    settings: settings ?? this.settings,
    previewingKey: clearPreview ? null : (previewingKey ?? this.previewingKey),
  );

  @override
  List<Object?> get props => [status, feedback, settings, previewingKey];
}

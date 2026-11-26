import 'package:equatable/equatable.dart';

import '../../domain/entities/alarm_permission_status.dart';

class AlarmGuideState extends Equatable {
  const AlarmGuideState({
    this.status = const AlarmPermissionStatus(),
    this.feedback,
  });

  final AlarmPermissionStatus status;
  final String? feedback;

  AlarmGuideState copyWith({
    AlarmPermissionStatus? status,
    String? feedback,
    bool clearFeedback = false,
  }) => AlarmGuideState(
    status: status ?? this.status,
    feedback: clearFeedback ? null : (feedback ?? this.feedback),
  );

  @override
  List<Object?> get props => [status, feedback];
}

import 'package:equatable/equatable.dart';

/// Local temporary offline alarm or shift-time override stored on this phone until next sync.
class OfflineAlarmOverride extends Equatable {
  const OfflineAlarmOverride({
    required this.id,
    this.shiftId,
    required this.placeName,
    required this.start,
    this.end,
    this.clearOnSync = true,
  });

  final String id;
  final String? shiftId;
  final String placeName;
  final DateTime start;
  final DateTime? end;
  final bool clearOnSync;

  @override
  List<Object?> get props => [id, shiftId, placeName, start, end, clearOnSync];
}

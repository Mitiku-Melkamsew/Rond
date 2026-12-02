import 'package:equatable/equatable.dart';

import '../../../places/domain/entities/place.dart';
import '../../domain/entities/night_view.dart';
import '../../domain/entities/schedule_data.dart';
import '../../domain/entities/time_range.dart';

class UncoveredNotice extends Equatable {
  const UncoveredNotice({
    required this.night,
    required this.range,
    this.shiftId,
  });

  final DateTime night;
  final TimeRange range;
  final String? shiftId;

  @override
  List<Object?> get props => [night, range, shiftId];
}

class ScheduleState extends Equatable {
  const ScheduleState({
    required this.night,
    this.loading = true,
    this.place,
    this.view,
    this.hasSlots = false,
    this.upcomingUncovered = const [],
    this.ungeneratedNights = 0,
    this.data,
    this.userNavigated = false,
    this.resetting = false,
    this.feedback,
    this.error,
  });

  final DateTime night;
  final bool loading;
  final Place? place;
  final NightView? view;
  final bool hasSlots;
  final List<UncoveredNotice> upcomingUncovered; // next 30 days (SHF-7)
  final int ungeneratedNights;
  final ScheduleData? data;
  final bool userNavigated;
  final bool resetting;
  final String? feedback;
  final String? error;

  @override
  List<Object?> get props => [
    night,
    loading,
    place,
    view,
    hasSlots,
    upcomingUncovered,
    ungeneratedNights,
    data,
    userNavigated,
    resetting,
    feedback,
    error,
  ];
}

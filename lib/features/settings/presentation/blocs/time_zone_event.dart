import 'package:equatable/equatable.dart';

sealed class TimeZoneEvent extends Equatable {
  const TimeZoneEvent();
  @override
  List<Object?> get props => [];
}

class TimeZoneStarted extends TimeZoneEvent {
  const TimeZoneStarted();
}

class TimeZoneSubmitted extends TimeZoneEvent {
  const TimeZoneSubmitted(this.zoneName);
  final String zoneName;
  @override
  List<Object?> get props => [zoneName];
}

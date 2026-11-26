import 'package:equatable/equatable.dart';

class TimeZoneState extends Equatable {
  const TimeZoneState({
    this.loading = true,
    this.zone = '',
    this.busy = false,
    this.error,
    this.done = false,
  });

  final bool loading;
  final String zone;
  final bool busy;
  final String? error;
  final bool done;

  TimeZoneState copyWith({
    bool? loading,
    String? zone,
    bool? busy,
    String? error,
    bool clearError = false,
    bool? done,
  }) => TimeZoneState(
    loading: loading ?? this.loading,
    zone: zone ?? this.zone,
    busy: busy ?? this.busy,
    error: clearError ? null : (error ?? this.error),
    done: done ?? this.done,
  );

  @override
  List<Object?> get props => [loading, zone, busy, error, done];
}

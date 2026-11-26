import 'package:equatable/equatable.dart';

import '../../domain/entities/manage_place_summary.dart';

class ManagePlaceState extends Equatable {
  const ManagePlaceState({
    this.loading = true,
    this.summary,
    this.error,
    this.deleted = false,
  });

  final bool loading;
  final ManagePlaceSummary? summary;
  final String? error;
  final bool deleted;

  ManagePlaceState copyWith({
    bool? loading,
    ManagePlaceSummary? summary,
    bool clearSummary = false,
    String? error,
    bool clearError = false,
    bool? deleted,
  }) => ManagePlaceState(
    loading: loading ?? this.loading,
    summary: clearSummary ? null : (summary ?? this.summary),
    error: clearError ? null : (error ?? this.error),
    deleted: deleted ?? this.deleted,
  );

  @override
  List<Object?> get props => [loading, summary, error, deleted];
}

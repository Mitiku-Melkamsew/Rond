import 'package:equatable/equatable.dart';

import '../../domain/entities/affected_guard.dart';
import '../../domain/entities/schedule_data.dart';
import '../../domain/entities/shift.dart';

class EditShiftState extends Equatable {
  const EditShiftState({
    this.shiftId = '',
    this.loading = true,
    this.data,
    this.start,
    this.end,
    this.guardIds = const [],
    this.conflicts = const {},
    this.readOnly = false,
    this.saving = false,
    this.error,
    this.affected,
    this.initialized = false,
  });

  final String shiftId;
  final bool loading;
  final EditShiftData? data;
  final DateTime? start;
  final DateTime? end;
  final List<String> guardIds;
  final Map<String, List<Shift>> conflicts;
  final bool readOnly;
  final bool saving;
  final String? error;
  final List<AffectedRow>? affected;
  final bool initialized;

  EditShiftState copyWith({
    String? shiftId,
    bool? loading,
    EditShiftData? data,
    DateTime? start,
    DateTime? end,
    List<String>? guardIds,
    Map<String, List<Shift>>? conflicts,
    bool? readOnly,
    bool? saving,
    String? error,
    bool clearError = false,
    List<AffectedRow>? affected,
    bool? initialized,
  }) => EditShiftState(
    shiftId: shiftId ?? this.shiftId,
    loading: loading ?? this.loading,
    data: data ?? this.data,
    start: start ?? this.start,
    end: end ?? this.end,
    guardIds: guardIds ?? this.guardIds,
    conflicts: conflicts ?? this.conflicts,
    readOnly: readOnly ?? this.readOnly,
    saving: saving ?? this.saving,
    error: clearError ? null : (error ?? this.error),
    affected: affected ?? this.affected,
    initialized: initialized ?? this.initialized,
  );

  @override
  List<Object?> get props => [
    shiftId,
    loading,
    data,
    start,
    end,
    guardIds,
    conflicts,
    readOnly,
    saving,
    error,
    affected,
    initialized,
  ];
}

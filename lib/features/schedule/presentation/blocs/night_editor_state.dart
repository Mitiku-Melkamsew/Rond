import 'package:equatable/equatable.dart';

import '../../domain/entities/night_rotation_planner.dart';
import '../../domain/usecases/watch_night_editor_data.dart';

class NightEditorState extends Equatable {
  const NightEditorState({
    required this.placeId,
    required this.night,
    this.loading = true,
    this.saving = false,
    this.initialized = false,
    this.saved = false,
    this.data,
    this.drafts = const [],
    this.initialDrafts = const [],
    this.conflictWarnings = const [],
    this.error,
  });

  final String placeId;
  final DateTime night;
  final bool loading;
  final bool saving;
  final bool initialized;
  final bool saved;
  final NightEditorData? data;
  final List<NightShiftDraft> drafts;

  /// The night as seeded from the saved shifts; used by "Reset this night".
  final List<NightShiftDraft> initialDrafts;
  final List<String> conflictWarnings;
  final String? error;

  NightEditorState copyWith({
    bool? loading,
    bool? saving,
    bool? initialized,
    bool? saved,
    NightEditorData? data,
    List<NightShiftDraft>? drafts,
    List<NightShiftDraft>? initialDrafts,
    List<String>? conflictWarnings,
    String? error,
    bool clearError = false,
  }) => NightEditorState(
    placeId: placeId,
    night: night,
    loading: loading ?? this.loading,
    saving: saving ?? this.saving,
    initialized: initialized ?? this.initialized,
    saved: saved ?? this.saved,
    data: data ?? this.data,
    drafts: drafts ?? this.drafts,
    initialDrafts: initialDrafts ?? this.initialDrafts,
    conflictWarnings: conflictWarnings ?? this.conflictWarnings,
    error: clearError ? null : (error ?? this.error),
  );

  @override
  List<Object?> get props => [
    placeId,
    night,
    loading,
    saving,
    initialized,
    saved,
    data,
    drafts,
    initialDrafts,
    conflictWarnings,
    error,
  ];
}

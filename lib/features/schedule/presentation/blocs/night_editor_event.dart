import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart' show TimeOfDay;

sealed class NightEditorEvent extends Equatable {
  const NightEditorEvent();

  @override
  List<Object?> get props => [];
}

class NightEditorStarted extends NightEditorEvent {
  const NightEditorStarted({required this.placeId, required this.night});

  final String placeId;
  final DateTime night;

  @override
  List<Object?> get props => [placeId, night];
}

/// Moves a timeline boundary by [deltaMinutes]. Boundary 0 is the night start,
/// `drafts.length` is the night end, and anything between is a shift start.
class NightEditorBoundaryDragged extends NightEditorEvent {
  const NightEditorBoundaryDragged(this.boundary, this.deltaMinutes);
  final int boundary;
  final int deltaMinutes;

  @override
  List<Object?> get props => [boundary, deltaMinutes];
}

/// Sets a timeline boundary to an exact time.
class NightEditorBoundaryPicked extends NightEditorEvent {
  const NightEditorBoundaryPicked(this.boundary, this.time);
  final int boundary;
  final TimeOfDay time;

  @override
  List<Object?> get props => [boundary, time];
}

/// Restores the night as it was when the editor opened.
class NightEditorResetRequested extends NightEditorEvent {
  const NightEditorResetRequested();
}

class NightEditorGuardToggled extends NightEditorEvent {
  const NightEditorGuardToggled(this.index, this.guardId);
  final int index;
  final String guardId;

  @override
  List<Object?> get props => [index, guardId];
}

class NightEditorShiftAdded extends NightEditorEvent {
  const NightEditorShiftAdded();
}

class NightEditorShiftRemoved extends NightEditorEvent {
  const NightEditorShiftRemoved(this.index);
  final int index;

  @override
  List<Object?> get props => [index];
}

class NightEditorSaved extends NightEditorEvent {
  const NightEditorSaved({required this.applyForward});
  final bool applyForward;

  @override
  List<Object?> get props => [applyForward];
}

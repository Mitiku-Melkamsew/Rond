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

class NightEditorSplitEquallyRequested extends NightEditorEvent {
  const NightEditorSplitEquallyRequested(this.count);
  final int count;

  @override
  List<Object?> get props => [count];
}

class NightEditorShiftStartPicked extends NightEditorEvent {
  const NightEditorShiftStartPicked(this.index, this.time);
  final int index;
  final TimeOfDay time;

  @override
  List<Object?> get props => [index, time];
}

class NightEditorShiftEndPicked extends NightEditorEvent {
  const NightEditorShiftEndPicked(this.index, this.time);
  final int index;
  final TimeOfDay time;

  @override
  List<Object?> get props => [index, time];
}

class NightEditorGuardToggled extends NightEditorEvent {
  const NightEditorGuardToggled(this.index, this.guardId);
  final int index;
  final String guardId;

  @override
  List<Object?> get props => [index, guardId];
}

class NightEditorShiftMoved extends NightEditorEvent {
  const NightEditorShiftMoved(this.oldIndex, this.newIndex);
  final int oldIndex;
  final int newIndex;

  @override
  List<Object?> get props => [oldIndex, newIndex];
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

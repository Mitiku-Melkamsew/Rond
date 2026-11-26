import 'package:equatable/equatable.dart';

sealed class RotationPreviewEvent extends Equatable {
  const RotationPreviewEvent();
  @override
  List<Object?> get props => [];
}

class RotationPreviewStarted extends RotationPreviewEvent {
  const RotationPreviewStarted({
    required this.placeId,
    this.initialLineup = const {},
  });

  final String placeId;
  final Map<String, int> initialLineup;

  @override
  List<Object?> get props => [placeId, initialLineup];
}

class RotationPreviewApplied extends RotationPreviewEvent {
  const RotationPreviewApplied();
}

import 'package:equatable/equatable.dart';

import '../../domain/entities/affected_guard.dart';
import '../../domain/entities/rotation_preview.dart';

class RotationPreviewState extends Equatable {
  const RotationPreviewState({
    this.placeId = '',
    this.loading = true,
    this.preview,
    this.error,
    this.applying = false,
    this.affected,
  });

  final String placeId;
  final bool loading;
  final RotationPreview? preview;
  final String? error;
  final bool applying;
  final List<AffectedRow>? affected;

  @override
  List<Object?> get props => [
    placeId,
    loading,
    preview,
    error,
    applying,
    affected,
  ];
}

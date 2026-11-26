import 'package:flutter/widgets.dart';

import '../theme/app_tokens.dart';

/// Empty space that works in both a Column and a Row.
abstract final class Gap {
  static const xs = SizedBox.square(dimension: AppSpacing.xs);
  static const sm = SizedBox.square(dimension: AppSpacing.sm);
  static const md = SizedBox.square(dimension: AppSpacing.md);
  static const lg = SizedBox.square(dimension: AppSpacing.lg);
  static const xl = SizedBox.square(dimension: AppSpacing.xl);
}

import 'package:flutter/material.dart';

import 'app_palette.dart';

/// Meaning-based colors. Use a Tone instead of a raw color wherever possible.
enum Tone { accent, success, warning, danger, neutral }

/// Picks readable text for any background color automatically.
Color onColor(Color c) =>
    c.computeLuminance() > 0.45 ? const Color(0xFF111111) : Colors.white;

@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.accent,
    required this.success,
    required this.warning,
    required this.danger,
    required this.muted,
    required this.outline,
    required this.surface,
  });

  factory AppColors.fromPalette() => const AppColors(
    accent: AppPalette.primary,
    success: AppPalette.success,
    warning: AppPalette.warning,
    danger: AppPalette.danger,
    muted: AppPalette.textMuted,
    outline: AppPalette.outline,
    surface: AppPalette.surface,
  );

  final Color accent, success, warning, danger, muted, outline, surface;

  Color tone(Tone t) => switch (t) {
    Tone.accent => accent,
    Tone.success => success,
    Tone.warning => warning,
    Tone.danger => danger,
    Tone.neutral => muted,
  };

  /// Soft background tinted with the tone color (banners, highlights).
  Color container(Tone t) => Color.alphaBlend(tone(t).withAlpha(46), surface);

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) => this;
}

extension AppThemeX on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>()!;
  ColorScheme get scheme => Theme.of(this).colorScheme;
  TextTheme get text => Theme.of(this).textTheme;
}

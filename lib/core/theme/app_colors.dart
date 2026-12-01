import 'package:flutter/material.dart';

import 'app_palette.dart';

/// Meaning-based colors. Use a Tone instead of a raw color wherever possible.
enum Tone { accent, success, warning, danger, neutral }

/// Picks readable text for any background color automatically.
Color onColor(Color c) =>
    c.computeLuminance() > 0.45 ? AppPalette.textPrimary : Colors.white;

@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.accent,
    required this.accentSoft,
    required this.success,
    required this.successSoft,
    required this.warning,
    required this.warningSoft,
    required this.danger,
    required this.dangerSoft,
    required this.dangerBorder,
    required this.muted,
    required this.outline,
    required this.surface,
    required this.surfaceSubtle,
  });

  factory AppColors.fromPalette() => const AppColors(
    accent: AppPalette.primary,
    accentSoft: AppPalette.primarySoft,
    success: AppPalette.success,
    successSoft: AppPalette.successSoft,
    warning: AppPalette.warning,
    warningSoft: AppPalette.warningSoft,
    danger: AppPalette.danger,
    dangerSoft: AppPalette.dangerSoft,
    dangerBorder: AppPalette.dangerBorder,
    muted: AppPalette.textMuted,
    outline: AppPalette.outline,
    surface: AppPalette.surface,
    surfaceSubtle: AppPalette.surfaceSubtle,
  );

  final Color accent,
      accentSoft,
      success,
      successSoft,
      warning,
      warningSoft,
      danger,
      dangerSoft,
      dangerBorder,
      muted,
      outline,
      surface,
      surfaceSubtle;

  Color tone(Tone t) => switch (t) {
    Tone.accent => accent,
    Tone.success => success,
    Tone.warning => warning,
    Tone.danger => danger,
    Tone.neutral => muted,
  };

  /// Soft pastel background container for status chips, banners, and status icons.
  Color container(Tone t) => switch (t) {
    Tone.accent => accentSoft,
    Tone.success => successSoft,
    Tone.warning => warningSoft,
    Tone.danger => dangerSoft,
    Tone.neutral => surfaceSubtle,
  };

  (Color bg, Color fg) avatarTone(String seed) {
    var hash = 0;
    for (final code in seed.trim().toLowerCase().codeUnits) {
      hash = (hash * 31 + code) & 0x7FFFFFFF;
    }
    return AppPalette.avatarTones[hash % AppPalette.avatarTones.length];
  }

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

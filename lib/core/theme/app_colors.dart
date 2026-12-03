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
    required this.background,
    required this.surface,
    required this.surfaceSubtle,
  });

  factory AppColors.fromBrightness(Brightness brightness) =>
      brightness == Brightness.dark ? AppColors.dark() : AppColors.light();

  factory AppColors.light() => const AppColors(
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
    background: AppPalette.background,
    surface: AppPalette.surface,
    surfaceSubtle: AppPalette.surfaceSubtle,
  );

  factory AppColors.dark() => const AppColors(
    accent: AppPalette.darkPrimary,
    accentSoft: AppPalette.darkPrimarySoft,
    success: AppPalette.darkSuccess,
    successSoft: AppPalette.darkSuccessSoft,
    warning: AppPalette.darkWarning,
    warningSoft: AppPalette.darkWarningSoft,
    danger: AppPalette.darkDanger,
    dangerSoft: AppPalette.darkDangerSoft,
    dangerBorder: AppPalette.darkDangerBorder,
    muted: AppPalette.darkTextMuted,
    outline: AppPalette.darkOutline,
    background: AppPalette.darkBackground,
    surface: AppPalette.darkSurface,
    surfaceSubtle: AppPalette.darkSurfaceSubtle,
  );

  /// Kept for existing call sites; the light palette is the default.
  factory AppColors.fromPalette() => AppColors.light();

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
      background,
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
  AppColors copyWith({
    Color? accent,
    Color? accentSoft,
    Color? success,
    Color? successSoft,
    Color? warning,
    Color? warningSoft,
    Color? danger,
    Color? dangerSoft,
    Color? dangerBorder,
    Color? muted,
    Color? outline,
    Color? background,
    Color? surface,
    Color? surfaceSubtle,
  }) => AppColors(
    accent: accent ?? this.accent,
    accentSoft: accentSoft ?? this.accentSoft,
    success: success ?? this.success,
    successSoft: successSoft ?? this.successSoft,
    warning: warning ?? this.warning,
    warningSoft: warningSoft ?? this.warningSoft,
    danger: danger ?? this.danger,
    dangerSoft: dangerSoft ?? this.dangerSoft,
    dangerBorder: dangerBorder ?? this.dangerBorder,
    muted: muted ?? this.muted,
    outline: outline ?? this.outline,
    background: background ?? this.background,
    surface: surface ?? this.surface,
    surfaceSubtle: surfaceSubtle ?? this.surfaceSubtle,
  );

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppColors(
      accent: mix(accent, other.accent),
      accentSoft: mix(accentSoft, other.accentSoft),
      success: mix(success, other.success),
      successSoft: mix(successSoft, other.successSoft),
      warning: mix(warning, other.warning),
      warningSoft: mix(warningSoft, other.warningSoft),
      danger: mix(danger, other.danger),
      dangerSoft: mix(dangerSoft, other.dangerSoft),
      dangerBorder: mix(dangerBorder, other.dangerBorder),
      muted: mix(muted, other.muted),
      outline: mix(outline, other.outline),
      background: mix(background, other.background),
      surface: mix(surface, other.surface),
      surfaceSubtle: mix(surfaceSubtle, other.surfaceSubtle),
    );
  }
}

extension AppThemeX on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>()!;
  ColorScheme get scheme => Theme.of(this).colorScheme;
  TextTheme get text => Theme.of(this).textTheme;
}

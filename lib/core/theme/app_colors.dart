import 'package:flutter/material.dart';

import 'app_palette.dart';

/// Colour roles. Use the role, not the hue: primary for actions, accent for brand
/// moments, success/warning/danger for status, muted/faint for secondary text.
enum Tone { primary, accent, success, warning, danger, neutral }

Color onColor(Color c) =>
    c.computeLuminance() > 0.19 ? AppPalette.textPrimary : Colors.white;

@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.primary,
    required this.primarySoft,
    required this.primaryBorder,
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
    required this.faint,
    required this.outline,
    required this.background,
    required this.surface,
    required this.surfaceSubtle,
    required this.shadow,
    required this.shadowStrong,
  });

  factory AppColors.fromBrightness(Brightness brightness) =>
      brightness == Brightness.dark ? AppColors.dark() : AppColors.light();

  factory AppColors.light() => const AppColors(
    primary: AppPalette.primary,
    primarySoft: AppPalette.primarySoft,
    primaryBorder: AppPalette.primaryBorder,
    accent: AppPalette.accent,
    accentSoft: AppPalette.accentSoft,
    success: AppPalette.success,
    successSoft: AppPalette.successSoft,
    warning: AppPalette.warning,
    warningSoft: AppPalette.warningSoft,
    danger: AppPalette.danger,
    dangerSoft: AppPalette.dangerSoft,
    dangerBorder: AppPalette.dangerBorder,
    muted: AppPalette.textMuted,
    faint: AppPalette.textFaint,
    outline: AppPalette.outline,
    background: AppPalette.background,
    surface: AppPalette.surface,
    surfaceSubtle: AppPalette.surfaceSubtle,
    shadow: AppPalette.shadow,
    shadowStrong: AppPalette.shadowStrong,
  );

  factory AppColors.dark() => const AppColors(
    primary: AppPalette.darkPrimary,
    primarySoft: AppPalette.darkPrimarySoft,
    primaryBorder: AppPalette.darkPrimaryBorder,
    accent: AppPalette.darkAccent,
    accentSoft: AppPalette.darkAccentSoft,
    success: AppPalette.darkSuccess,
    successSoft: AppPalette.darkSuccessSoft,
    warning: AppPalette.darkWarning,
    warningSoft: AppPalette.darkWarningSoft,
    danger: AppPalette.darkDanger,
    dangerSoft: AppPalette.darkDangerSoft,
    dangerBorder: AppPalette.darkDangerBorder,
    muted: AppPalette.darkTextMuted,
    faint: AppPalette.darkTextFaint,
    outline: AppPalette.darkOutline,
    background: AppPalette.darkBackground,
    surface: AppPalette.darkSurface,
    surfaceSubtle: AppPalette.darkSurfaceSubtle,
    shadow: Colors.transparent,
    shadowStrong: Colors.transparent,
  );

  factory AppColors.fromPalette() => AppColors.light();

  final Color primary,
      primarySoft,
      primaryBorder,
      accent,
      accentSoft,
      success,
      successSoft,
      warning,
      warningSoft,
      danger,
      dangerSoft,
      dangerBorder,
      muted,
      faint,
      outline,
      background,
      surface,
      surfaceSubtle,
      shadow,
      shadowStrong;

  Color tone(Tone t) => switch (t) {
    Tone.primary => primary,
    Tone.accent => accent,
    Tone.success => success,
    Tone.warning => warning,
    Tone.danger => danger,
    Tone.neutral => muted,
  };

  Color container(Tone t) => switch (t) {
    Tone.primary => primarySoft,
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
    Color? primary,
    Color? primarySoft,
    Color? primaryBorder,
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
    Color? faint,
    Color? outline,
    Color? background,
    Color? surface,
    Color? surfaceSubtle,
    Color? shadow,
    Color? shadowStrong,
  }) => AppColors(
    primary: primary ?? this.primary,
    primarySoft: primarySoft ?? this.primarySoft,
    primaryBorder: primaryBorder ?? this.primaryBorder,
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
    faint: faint ?? this.faint,
    outline: outline ?? this.outline,
    background: background ?? this.background,
    surface: surface ?? this.surface,
    surfaceSubtle: surfaceSubtle ?? this.surfaceSubtle,
    shadow: shadow ?? this.shadow,
    shadowStrong: shadowStrong ?? this.shadowStrong,
  );

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppColors(
      primary: mix(primary, other.primary),
      primarySoft: mix(primarySoft, other.primarySoft),
      primaryBorder: mix(primaryBorder, other.primaryBorder),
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
      faint: mix(faint, other.faint),
      outline: mix(outline, other.outline),
      background: mix(background, other.background),
      surface: mix(surface, other.surface),
      surfaceSubtle: mix(surfaceSubtle, other.surfaceSubtle),
      shadow: mix(shadow, other.shadow),
      shadowStrong: mix(shadowStrong, other.shadowStrong),
    );
  }
}

extension AppThemeX on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>()!;
  ColorScheme get scheme => Theme.of(this).colorScheme;
  TextTheme get text => Theme.of(this).textTheme;
}

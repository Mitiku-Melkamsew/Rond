import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_palette.dart';
import 'app_tokens.dart';

/// Builds the whole app theme from [AppPalette] + app_tokens.
/// No screen hard-codes a color or size.
ThemeData buildAppTheme({Brightness brightness = Brightness.light}) {
  final c = AppColors.fromBrightness(brightness);
  final isDark = brightness == Brightness.dark;

  final scheme = isDark
      ? ColorScheme.dark(
          primary: c.primary,
          onPrimary: onColor(c.primary),
          secondary: c.primary,
          onSecondary: onColor(c.primary),
          surface: c.surface,
          onSurface: AppPalette.darkTextPrimary,
          onSurfaceVariant: c.muted,
          error: c.danger,
          onError: onColor(c.danger),
          outline: c.outline,
        )
      : ColorScheme.light(
          primary: c.primary,
          onPrimary: onColor(c.primary),
          secondary: c.primary,
          onSecondary: onColor(c.primary),
          surface: c.surface,
          onSurface: AppPalette.textPrimary,
          onSurfaceVariant: c.muted,
          error: c.danger,
          onError: onColor(c.danger),
          outline: c.outline,
        );

  final text = const TextTheme(
    displayLarge: TextStyle(
      fontSize: AppFont.hero,
      fontWeight: AppWeight.bold,
      letterSpacing: -0.8,
      height: 1.05,
      fontFeatures: [FontFeature.tabularFigures()],
    ),
    headlineLarge: TextStyle(
      fontSize: AppFont.display,
      fontWeight: AppWeight.bold,
      letterSpacing: -0.6,
      height: 1.1,
    ),
    headlineMedium: TextStyle(
      fontSize: AppFont.title,
      fontWeight: AppWeight.bold,
      letterSpacing: -0.4,
    ),
    titleLarge: TextStyle(
      fontSize: AppFont.heading,
      fontWeight: AppWeight.bold,
      letterSpacing: -0.2,
    ),
    titleMedium: TextStyle(
      fontSize: AppFont.bodyLarge,
      fontWeight: AppWeight.semibold,
    ),
    bodyLarge: TextStyle(fontSize: AppFont.bodyLarge),
    bodyMedium: TextStyle(fontSize: AppFont.body),
    bodySmall: TextStyle(fontSize: AppFont.caption),
    labelLarge: TextStyle(
      fontSize: AppFont.bodyLarge,
      fontWeight: AppWeight.semibold,
    ),
    labelMedium: TextStyle(
      fontSize: AppFont.body,
      fontWeight: AppWeight.semibold,
    ),
    labelSmall: TextStyle(
      fontSize: AppFont.caption,
      fontWeight: AppWeight.semibold,
    ),
  ).apply(bodyColor: scheme.onSurface, displayColor: scheme.onSurface);

  final buttonShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(AppRadius.lg),
  );
  const minSize = Size.fromHeight(AppSizes.minTap);

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    textTheme: text,
    scaffoldBackgroundColor: c.background,
    extensions: [c],
    appBarTheme: AppBarTheme(
      backgroundColor: c.background,
      foregroundColor: scheme.onSurface,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: text.titleLarge,
    ),
    cardTheme: CardThemeData(
      color: c.surface,
      elevation: 0,
      shadowColor: isDark ? Colors.transparent : c.shadowStrong,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        side: BorderSide(color: c.outline.withAlpha(isDark ? 220 : 180)),
      ),
    ),
    dividerTheme: DividerThemeData(
      color: c.outline.withAlpha(isDark ? 180 : 255),
      thickness: 1,
      space: 1,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: c.surfaceSubtle,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: BorderSide(color: c.outline),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: BorderSide(color: c.outline),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: BorderSide(color: c.primary, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: BorderSide(color: c.danger, width: 1.2),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: BorderSide(color: c.danger, width: 1.5),
      ),
      errorStyle: TextStyle(color: c.danger, fontSize: AppFont.body),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: minSize,
        shape: buttonShape,
        elevation: 0,
        textStyle: text.labelLarge,
        disabledBackgroundColor: isDark ? c.primarySoft : c.surfaceSubtle,
        disabledForegroundColor: c.muted,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: minSize,
        shape: buttonShape,
        side: BorderSide(color: c.outline, width: 1.2),
        backgroundColor: c.surface,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(AppSizes.minTap, AppSizes.minTap),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: c.surface,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: c.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xs,
        AppSpacing.lg,
        AppSpacing.md,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: c.surface,
      surfaceTintColor: Colors.transparent,
      indicatorColor: Colors.transparent,
      elevation: 0,
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(
          color: s.contains(WidgetState.selected) ? c.primary : c.muted,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => TextStyle(
          fontSize: AppFont.caption,
          fontWeight: s.contains(WidgetState.selected)
              ? AppWeight.semibold
              : AppWeight.regular,
          color: s.contains(WidgetState.selected) ? c.primary : c.muted,
        ),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: c.primary),
    chipTheme: ChipThemeData(
      showCheckmark: false,
      side: BorderSide.none,
      backgroundColor: c.surfaceSubtle,
      selectedColor: c.primary,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      labelStyle: WidgetStateTextStyle.resolveWith(
        (s) => text.labelMedium!.copyWith(
          color: s.contains(WidgetState.selected)
              ? scheme.onPrimary
              : scheme.onSurface,
        ),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? c.primary : c.muted,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? c.primary.withAlpha(120)
            : c.surfaceSubtle,
      ),
    ),
  );
}

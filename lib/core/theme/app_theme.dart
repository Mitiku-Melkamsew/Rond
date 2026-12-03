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
          primary: c.accent,
          onPrimary: onColor(c.accent),
          secondary: c.accent,
          onSecondary: onColor(c.accent),
          surface: c.surface,
          onSurface: AppPalette.darkTextPrimary,
          onSurfaceVariant: c.muted,
          error: c.danger,
          onError: onColor(c.danger),
          outline: c.outline,
        )
      : ColorScheme.light(
          primary: c.accent,
          onPrimary: onColor(c.accent),
          secondary: c.accent,
          onSecondary: onColor(c.accent),
          surface: c.surface,
          onSurface: AppPalette.textPrimary,
          onSurfaceVariant: c.muted,
          error: c.danger,
          onError: onColor(c.danger),
          outline: c.outline,
        );

  final text = const TextTheme(
    headlineMedium: TextStyle(
      fontSize: AppFont.title,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.5,
    ),
    titleLarge: TextStyle(
      fontSize: AppFont.heading,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.2,
    ),
    titleMedium: TextStyle(
      fontSize: AppFont.bodyLarge,
      fontWeight: FontWeight.w600,
    ),
    bodyLarge: TextStyle(fontSize: AppFont.bodyLarge),
    bodyMedium: TextStyle(fontSize: AppFont.body),
    bodySmall: TextStyle(fontSize: AppFont.caption),
    labelLarge: TextStyle(
      fontSize: AppFont.bodyLarge,
      fontWeight: FontWeight.w600,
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
      shadowColor: isDark ? Colors.transparent : const Color(0x140F172A),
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
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: BorderSide(color: c.accent, width: 1.5),
      ),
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
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: c.surface,
      surfaceTintColor: Colors.transparent,
      indicatorColor: Colors.transparent,
      elevation: 0,
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(
          color: s.contains(WidgetState.selected) ? c.accent : c.muted,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => TextStyle(
          fontSize: AppFont.caption,
          fontWeight: s.contains(WidgetState.selected)
              ? FontWeight.w600
              : FontWeight.w500,
          color: s.contains(WidgetState.selected) ? c.accent : c.muted,
        ),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: c.accent),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? c.accent : c.muted,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? c.accent.withAlpha(120)
            : c.surfaceSubtle,
      ),
    ),
  );
}

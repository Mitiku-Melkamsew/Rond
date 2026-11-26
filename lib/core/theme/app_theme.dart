import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_palette.dart';
import 'app_tokens.dart';

/// Builds the whole app theme from AppPalette + app_tokens. No screen hard-codes a color or size.
ThemeData buildAppTheme() {
  final scheme = ColorScheme.dark(
    primary: AppPalette.primary,
    onPrimary: onColor(AppPalette.primary),
    secondary: AppPalette.primary,
    onSecondary: onColor(AppPalette.primary),
    surface: AppPalette.surface,
    onSurface: AppPalette.textPrimary,
    onSurfaceVariant: AppPalette.textMuted,
    error: AppPalette.danger,
    onError: onColor(AppPalette.danger),
    outline: AppPalette.outline,
  );

  final text =
      const TextTheme(
        headlineMedium: TextStyle(
          fontSize: AppFont.title,
          fontWeight: FontWeight.w700,
        ),
        titleLarge: TextStyle(
          fontSize: AppFont.heading,
          fontWeight: FontWeight.w700,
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
      ).apply(
        bodyColor: AppPalette.textPrimary,
        displayColor: AppPalette.textPrimary,
      );

  final shape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(AppRadius.md),
  );
  const minSize = Size.fromHeight(AppSizes.minTap);

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    textTheme: text,
    scaffoldBackgroundColor: AppPalette.background,
    extensions: [AppColors.fromPalette()],
    appBarTheme: AppBarTheme(
      backgroundColor: AppPalette.background,
      foregroundColor: AppPalette.textPrimary,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: text.titleLarge,
    ),
    cardTheme: CardThemeData(
      color: AppPalette.surface,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        side: const BorderSide(color: AppPalette.outline),
      ),
    ),
    dividerTheme: const DividerThemeData(color: AppPalette.outline, space: 1),
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: const BorderSide(
          color: AppPalette.outline,
          width: AppSizes.border,
        ),
      ),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.lg,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(minimumSize: minSize, shape: shape),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: minSize,
        shape: shape,
        side: const BorderSide(
          color: AppPalette.outline,
          width: AppSizes.border,
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(AppSizes.minTap, AppSizes.minTap),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppPalette.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppPalette.surface,
      indicatorColor: AppPalette.primary.withAlpha(46),
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(
          color: s.contains(WidgetState.selected)
              ? AppPalette.primary
              : AppPalette.textMuted,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => TextStyle(
          fontSize: AppFont.caption,
          fontWeight: FontWeight.w600,
          color: s.contains(WidgetState.selected)
              ? AppPalette.primary
              : AppPalette.textMuted,
        ),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: shape,
    ),
  );
}

import 'package:flutter/material.dart';

abstract final class AppColors {
  static const background = Color(0xFF0F1720);
  static const surface = Color(0xFF18232F);
  static const outline = Color(0xFF2C3E50);
  static const text = Color(0xFFE8EEF4);
  static const muted = Color(0xFFA5B4C3);
  static const amber = Color(0xFFF2A93B);
  static const onAmber = Color(0xFF1A1203);
  static const ok = Color(0xFF4CC38A);
  static const bad = Color(0xFFFF8A7A);
}

ThemeData buildDarkTheme() {
  const scheme = ColorScheme.dark(
    primary: AppColors.amber,
    onPrimary: AppColors.onAmber,
    surface: AppColors.surface,
    onSurface: AppColors.text,
    error: AppColors.bad,
    outline: AppColors.outline,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.background,
    cardTheme: CardThemeData(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.outline),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: AppColors.surface,
    ),
  );
}

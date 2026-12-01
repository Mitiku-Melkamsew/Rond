import 'package:flutter/material.dart';

/// ===========================================================================
///  THE ONLY PLACE TO CHANGE THE APP'S COLORS.
///  Light, calm, high-contrast watch palette with cobalt primary accent.
/// ===========================================================================
abstract final class AppPalette {
  static const Color primary = Color(0xFF1D5CE5);
  static const Color primarySoft = Color(0xFFEEF4FF);
  static const Color primaryOnDark = Color(0xFF3E75EE);

  static const Color success = Color(0xFF16A34A);
  static const Color successSoft = Color(0xFFDCFCE7);

  static const Color warning = Color(0xFFB45309);
  static const Color warningSoft = Color(0xFFFEF3C7);

  static const Color danger = Color(0xFFDC2626);
  static const Color dangerSoft = Color(0xFFFEF2F2);
  static const Color dangerBorder = Color(0xFFFCA5A5);

  static const Color background = Color(0xFFF5F7FA);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceSubtle = Color(0xFFF1F5F9);
  static const Color outline = Color(0xFFE2E8F0);

  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textMuted = Color(0xFF64748B);

  static const List<(Color bg, Color fg)> avatarTones = [
    (Color(0xFFD1FAE5), Color(0xFF065F46)), // soft mint
    (Color(0xFFE0E7FF), Color(0xFF3730A3)), // soft lavender
    (Color(0xFFFCE7F3), Color(0xFF9D174D)), // soft rose
    (Color(0xFFFEF3C7), Color(0xFF92400E)), // soft amber
    (Color(0xFFE0F2FE), Color(0xFF075985)), // soft sky
  ];
}

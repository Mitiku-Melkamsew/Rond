import 'package:flutter/material.dart';

/// ===========================================================================
///  THE ONLY PLACE TO CHANGE THE APP'S COLORS.
///  Light, calm, high-contrast watch palette with cobalt primary accent,
///  plus a deep night palette for 2–4 AM use.
/// ===========================================================================
abstract final class AppPalette {
  // ---- Light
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

  // ---- Dark
  static const Color darkPrimary = Color(0xFF5B8DEF);
  static const Color darkPrimarySoft = Color(0xFF16233D);
  static const Color darkSuccess = Color(0xFF4ADE80);
  static const Color darkSuccessSoft = Color(0xFF0F2A1D);
  static const Color darkWarning = Color(0xFFF59E0B);
  static const Color darkWarningSoft = Color(0xFF2A2110);
  static const Color darkDanger = Color(0xFFF87171);
  static const Color darkDangerSoft = Color(0xFF2A1416);
  static const Color darkDangerBorder = Color(0xFF7F1D1D);

  static const Color darkBackground = Color(0xFF0B1220);
  static const Color darkSurface = Color(0xFF111A2B);
  static const Color darkSurfaceSubtle = Color(0xFF162033);
  static const Color darkOutline = Color(0xFF24324A);

  static const Color darkTextPrimary = Color(0xFFE6EAF2);
  static const Color darkTextMuted = Color(0xFF94A3B8);

  static const List<(Color bg, Color fg)> avatarTones = [
    (Color(0xFFD1FAE5), Color(0xFF065F46)), // soft mint
    (Color(0xFFE0E7FF), Color(0xFF3730A3)), // soft lavender
    (Color(0xFFFCE7F3), Color(0xFF9D174D)), // soft rose
    (Color(0xFFFEF3C7), Color(0xFF92400E)), // soft amber
    (Color(0xFFE0F2FE), Color(0xFF075985)), // soft sky
  ];
}

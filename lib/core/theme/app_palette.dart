import 'package:flutter/material.dart';

/// Raw colour scales. Screens never read these directly: they read semantic roles
/// from AppColors (primary, accent, success, ...). Every hue has the same shade
/// ladder (50 lightest to 900 darkest), so a new tint is picked from the ladder
/// and never invented per screen.

/// Neutral, tinted slightly blue so greys feel part of the brand.
abstract final class Slate {
  static const Color s0 = Color(0xFFFFFFFF);
  static const Color s50 = Color(0xFFF5F7FA);
  static const Color s100 = Color(0xFFF1F5F9);
  static const Color s200 = Color(0xFFE2E8F0);
  static const Color s300 = Color(0xFFCBD5E1);
  static const Color s400 = Color(0xFF94A3B8);
  static const Color s500 = Color(0xFF64748B);
  static const Color s600 = Color(0xFF475569);
  static const Color s700 = Color(0xFF334155);
  static const Color s800 = Color(0xFF1E293B);
  static const Color s900 = Color(0xFF0F172A);
}

/// Dark-theme neutrals (night surfaces).
abstract final class Night {
  static const Color n100 = Color(0xFFE6EAF2); // text on dark
  static const Color n700 = Color(0xFF24324A); // outline
  static const Color n800 = Color(0xFF162033); // subtle surface
  static const Color n900 = Color(0xFF111A2B); // surface
  static const Color n950 = Color(0xFF0B1220); // background
}

/// Primary: cobalt. Actions, links, selected state, focus.
abstract final class Cobalt {
  static const Color s50 = Color(0xFFEEF4FF);
  static const Color s100 = Color(0xFFDCE7FF);
  static const Color s200 = Color(0xFFBBD3FF);
  static const Color s300 = Color(0xFF9CC0FF);
  static const Color s400 = Color(0xFF5B8DEF);
  static const Color s500 = Color(0xFF3E75EE);
  static const Color s600 = Color(0xFF1D5CE5);
  static const Color s700 = Color(0xFF1D4FC0);
  static const Color s800 = Color(0xFF2B4A8B);
  static const Color s900 = Color(0xFF16233D);
}

/// Accent: moon violet. Brand moments only (mark, highlights). Never for status.
abstract final class Violet {
  static const Color s50 = Color(0xFFF5F3FF);
  static const Color s100 = Color(0xFFEDE9FE);
  static const Color s200 = Color(0xFFDDD6FE);
  static const Color s300 = Color(0xFFC4B5FD);
  static const Color s400 = Color(0xFFA78BFA);
  static const Color s500 = Color(0xFF8B5CF6);
  static const Color s600 = Color(0xFF7C3AED);
  static const Color s700 = Color(0xFF6D28D9);
  static const Color s800 = Color(0xFF5B21B6);
  static const Color s900 = Color(0xFF231B45);
}

/// Success: green. Covered, on duty, saved.
abstract final class Green {
  static const Color s50 = Color(0xFFF0FDF4);
  static const Color s100 = Color(0xFFDCFCE7);
  static const Color s300 = Color(0xFF86EFAC);
  static const Color s400 = Color(0xFF4ADE80);
  static const Color s600 = Color(0xFF16A34A);
  static const Color s700 = Color(0xFF15803D);
  static const Color s900 = Color(0xFF0F2A1D);
}

/// Warning: amber. Needs attention soon, stale data, missing permission.
abstract final class Amber {
  static const Color s50 = Color(0xFFFFFBEB);
  static const Color s100 = Color(0xFFFEF3C7);
  static const Color s300 = Color(0xFFFCD34D);
  static const Color s500 = Color(0xFFF59E0B);
  static const Color s700 = Color(0xFFB45309);
  static const Color s800 = Color(0xFF92400E);
  static const Color s900 = Color(0xFF2A2110);
}

/// Danger: red. Gaps, errors, destructive actions.
abstract final class Red {
  static const Color s50 = Color(0xFFFEF2F2);
  static const Color s100 = Color(0xFFFEE2E2);
  static const Color s300 = Color(0xFFFCA5A5);
  static const Color s400 = Color(0xFFF87171);
  static const Color s600 = Color(0xFFDC2626);
  static const Color s700 = Color(0xFFB91C1C);
  static const Color s800 = Color(0xFF7F1D1D);
  static const Color s900 = Color(0xFF2A1416);
}

/// Role to shade mapping. Light and dark pick different steps of the same ladders.
abstract final class AppPalette {
  // ---- Light
  static const Color primary = Cobalt.s600;
  static const Color primarySoft = Cobalt.s50;
  static const Color primaryBorder = Cobalt.s200;
  static const Color primaryOnDark = Cobalt.s500;
  static const Color accent = Violet.s600;
  static const Color accentSoft = Violet.s50;

  static const Color success = Green.s700;
  static const Color successSoft = Green.s100;

  static const Color warning = Amber.s700;
  static const Color warningSoft = Amber.s100;

  static const Color danger = Red.s700;
  static const Color dangerSoft = Red.s50;
  static const Color dangerBorder = Red.s300;

  static const Color background = Slate.s50;
  static const Color surface = Slate.s0;
  static const Color surfaceSubtle = Slate.s100;
  static const Color outline = Slate.s200;

  static const Color textPrimary = Slate.s900;
  static const Color textMuted = Slate.s500;
  static const Color textFaint = Slate.s400;

  /// Neutral shadows for light-theme cards. Dark theme uses borders instead.
  static const Color shadow = Color(0x0D0F172A);
  static const Color shadowStrong = Color(0x140F172A);

  // ---- Dark
  static const Color darkPrimary = Cobalt.s400;
  static const Color darkPrimarySoft = Cobalt.s900;
  static const Color darkPrimaryBorder = Cobalt.s800;
  static const Color darkAccent = Violet.s400;
  static const Color darkAccentSoft = Violet.s900;
  static const Color darkSuccess = Green.s400;
  static const Color darkSuccessSoft = Green.s900;
  static const Color darkWarning = Amber.s500;
  static const Color darkWarningSoft = Amber.s900;
  static const Color darkDanger = Red.s400;
  static const Color darkDangerSoft = Red.s900;
  static const Color darkDangerBorder = Red.s800;

  static const Color darkBackground = Night.n950;
  static const Color darkSurface = Night.n900;
  static const Color darkSurfaceSubtle = Night.n800;
  static const Color darkOutline = Night.n700;

  static const Color darkTextPrimary = Night.n100;
  static const Color darkTextMuted = Slate.s400;
  static const Color darkTextFaint = Slate.s500;

  static const List<(Color bg, Color fg)> avatarTones = [
    (Color(0xFFD1FAE5), Color(0xFF065F46)), // soft mint
    (Color(0xFFE0E7FF), Color(0xFF3730A3)), // soft lavender
    (Color(0xFFFCE7F3), Color(0xFF9D174D)), // soft rose
    (Color(0xFFFEF3C7), Color(0xFF92400E)), // soft amber
    (Color(0xFFE0F2FE), Color(0xFF075985)), // soft sky
  ];
}

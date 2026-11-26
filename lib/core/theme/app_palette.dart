import 'package:flutter/material.dart';

/// ===========================================================================
///  THE ONLY PLACE TO CHANGE THE APP'S COLORS.
///  Change `primary` and buttons, navigation, links and highlights all follow.
///  Text on top of a color is chosen automatically (see onColor in app_colors.dart).
/// ===========================================================================
abstract final class AppPalette {
  static const Color primary = Color(
    0xFFF2A93B,
  ); // <- main brand color: change this ONE line

  static const Color success = Color(
    0xFF4CC38A,
  ); // on duty, call buttons, synced
  static const Color warning = Color(
    0xFFF2A93B,
  ); // offline, uncovered-time warnings
  static const Color danger = Color(0xFFFF8A7A); // errors, destructive actions

  static const Color background = Color(0xFF0F1720);
  static const Color surface = Color(0xFF18232F);
  static const Color outline = Color(0xFF2C3E50);
  static const Color textPrimary = Color(0xFFE8EEF4);
  static const Color textMuted = Color(0xFFA5B4C3);
}

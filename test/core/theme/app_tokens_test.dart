import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rond/core/theme/app_colors.dart';
import 'package:rond/core/theme/app_palette.dart';
import 'package:rond/core/theme/app_tokens.dart';

double _contrastRatio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final lighter = math.max(la, lb);
  final darker = math.min(la, lb);
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  test('NFR-MNT-1 font scale only goes up', () {
    const scale = [
      AppFont.caption,
      AppFont.body,
      AppFont.bodyLarge,
      AppFont.heading,
      AppFont.title,
      AppFont.display,
      AppFont.hero,
    ];
    for (var i = 1; i < scale.length; i++) {
      expect(scale[i], greaterThan(scale[i - 1]));
    }
  });

  test('NFR-MNT-1 spacing scale only goes up', () {
    const scale = [
      AppSpacing.xs,
      AppSpacing.sm,
      AppSpacing.md,
      AppSpacing.lg,
      AppSpacing.xl,
      AppSpacing.xxl,
      AppSpacing.xxxl,
    ];
    for (var i = 1; i < scale.length; i++) {
      expect(scale[i], greaterThan(scale[i - 1]));
    }
  });

  test('NFR-MNT-1 primary and accent are different hues in both themes', () {
    for (final c in [AppColors.light(), AppColors.dark()]) {
      expect(c.primary, isNot(c.accent));
      expect(c.tone(Tone.accent), c.accent);
      expect(c.container(Tone.primary), c.primarySoft);
    }
  });

  test(
    'NFR-MNT-1 onColor achieves WCAG AA contrast for semantic button fills',
    () {
      for (final c in [AppColors.light(), AppColors.dark()]) {
        for (final fill in [
          c.primary,
          c.accent,
          c.success,
          c.warning,
          c.danger,
        ]) {
          expect(
            _contrastRatio(onColor(fill), fill),
            greaterThanOrEqualTo(4.5),
          );
        }
      }
      expect(onColor(AppColors.dark().primary), AppPalette.textPrimary);
      expect(onColor(AppColors.dark().danger), AppPalette.textPrimary);
      expect(onColor(AppColors.light().primary), Colors.white);
    },
  );

  test('NFR-MNT-1 status foregrounds meet WCAG AA on soft containers', () {
    for (final c in [AppColors.light(), AppColors.dark()]) {
      for (final tone in [
        Tone.primary,
        Tone.success,
        Tone.warning,
        Tone.danger,
      ]) {
        expect(
          _contrastRatio(c.tone(tone), c.container(tone)),
          greaterThanOrEqualTo(4.5),
        );
      }
    }
  });
}

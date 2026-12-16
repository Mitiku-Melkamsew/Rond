import 'package:flutter/painting.dart';

/// Design scales. Pick a step from the scale; never type a raw number in a widget.
/// Change a value here and every screen follows.

/// Spacing: 1, 2, 4, 8, 12, 16, 24, 32, 48.
abstract final class AppSpacing {
  static const double hairline = 1; // divider thickness
  static const double xxs = 2; // tight gap between stacked labels
  static const double xs = 4, sm = 8, md = 12, lg = 16, xl = 24, xxl = 32;
  static const double xxxl = 48;
}

/// Corner radius: 8, 12, 16, 22, pill.
abstract final class AppRadius {
  static const double sm = 8, md = 12, lg = 16, xl = 22, pill = 999;
}

abstract final class AppSizes {
  static const double minTap =
      50; // minimum touch target for buttons and fields
  static const double iconButton = 40;
  static const double backButton = 48; // rounded back button
  static const double pill = 44; // sync pill, filter chips
  static const double callChip = 52; // tap-to-call guard chip
  static const double avatar = 40;
  static const double icon = 20;
  static const double iconSmall = 18;
  static const double iconMedium = 24;
  static const double iconLarge = 40;
  static const double pagePadding = 20;
  static const double timelineGutter = 92; // time labels column in the timeline
  static const double timelineRailWidth = 56;
  static const double border = 1.0;
  static const double maxContentWidth = 560;
}

/// Font sizes: 12, 14, 16, 20, 24, 32, 40. Hierarchy comes from size, weight and
/// colour together: big and bold for what matters, small and muted for the rest.
abstract final class AppFont {
  static const double caption = 12;
  static const double body = 14;
  static const double bodyLarge = 16;
  static const double heading = 20;

  /// Sub-page titles.
  static const double title = 24;

  /// Tab titles.
  static const double display = 32;

  /// The one number that matters, e.g. tonight's shift time.
  static const double hero = 40;
}

/// Only three weights. Regular for reading, semibold for labels, bold for titles.
abstract final class AppWeight {
  static const FontWeight regular = FontWeight.w400;
  static const FontWeight semibold = FontWeight.w600;
  static const FontWeight bold = FontWeight.w700;
}

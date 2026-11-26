/// Spacing, radii, sizes and font sizes. Change a value here and every screen follows.
abstract final class AppSpacing {
  static const double xs = 4, sm = 8, md = 12, lg = 16, xl = 24, xxl = 32;
}

abstract final class AppRadius {
  static const double sm = 8, md = 12, lg = 16, xl = 20, pill = 999;
}

abstract final class AppSizes {
  static const double minTap =
      48; // minimum touch target for buttons and fields
  static const double iconButton = 44;
  static const double icon = 22;
  static const double iconLarge = 40;
  static const double pagePadding = 16;
  static const double border = 1.5;
  static const double maxContentWidth = 560;
}

abstract final class AppFont {
  static const double display = 40,
      title = 26,
      heading = 20,
      bodyLarge = 16,
      body = 14,
      caption = 12;
}

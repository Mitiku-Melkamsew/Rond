/// User's display preference. Pure Dart so the domain can store it without
/// importing Flutter.
enum AppThemePreference {
  system,
  light,
  dark;

  static AppThemePreference fromName(String? value) {
    for (final mode in values) {
      if (mode.name == value) return mode;
    }
    return system;
  }
}

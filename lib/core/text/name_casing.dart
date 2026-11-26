/// Consistent text normalization for database storage and Title Case display.
abstract final class NameCasing {
  static String _collapse(String raw) =>
      raw.trim().replaceAll(RegExp(r'\s+'), ' ');

  /// Canonical database storage form: trimmed, single-spaced, lowercase.
  static String normalizeForDb(String raw) => _collapse(raw).toLowerCase();

  /// Joins first and last name into a canonical lowercase full name for DB storage.
  static String joinForDb(String firstName, String lastName) {
    final f = normalizeForDb(firstName);
    final l = normalizeForDb(lastName);
    if (f.isEmpty) return l;
    if (l.isEmpty) return f;
    return '$f $l';
  }

  /// Display form: Title Case words (e.g. "adane kebede" -> "Adane Kebede").
  static String titleCase(String raw) {
    final cleaned = _collapse(raw);
    if (cleaned.isEmpty) return '';
    return cleaned
        .split(' ')
        .map(
          (w) => w.isEmpty
              ? ''
              : '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}',
        )
        .join(' ');
  }

  /// Splits a legacy single-string name into first and last parts.
  static ({String firstName, String lastName}) splitName(String fullName) {
    final cleaned = _collapse(fullName);
    if (cleaned.isEmpty) return (firstName: '', lastName: '');
    final idx = cleaned.indexOf(' ');
    if (idx < 0) return (firstName: cleaned, lastName: '');
    return (
      firstName: cleaned.substring(0, idx),
      lastName: cleaned.substring(idx + 1),
    );
  }

  /// Predictable first-time password from first name and phone digits (>= 6 chars).
  static String predictInitialPassword({
    required String firstName,
    required String phone,
  }) {
    final first = firstName.trim().toLowerCase().replaceAll(
      RegExp(r'[^a-z0-9]'),
      '',
    );
    final digits = phone.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return first;
    final neededDigits = 6 - first.length;
    final suffixLen = neededDigits > 4 ? neededDigits : 4;
    final take = suffixLen > digits.length ? digits.length : suffixLen;
    return '$first${digits.substring(digits.length - take)}';
  }
}

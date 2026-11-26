/// Shared PostgreSQL/SQLite text date and wall-clock time codecs.
abstract final class PgCodecs {
  static Duration parseTime(String hhmmss) {
    final p = hhmmss.split(':');
    return Duration(hours: int.parse(p[0]), minutes: int.parse(p[1]));
  }

  static String formatTime(Duration d) {
    final hours = d.inHours.toString().padLeft(2, '0');
    final minutes = (d.inMinutes % 60).toString().padLeft(2, '0');
    return '$hours:$minutes:00';
  }

  static String formatDate(DateTime d) {
    final year = d.year.toString().padLeft(4, '0');
    final month = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  static DateTime parseDate(String yyyymmdd) =>
      DateTime.parse('${yyyymmdd}T00:00:00Z');
}

import 'package:flutter_test/flutter_test.dart';
import 'package:rond/core/data/pg_codecs.dart';

void main() {
  test(
    'NFR-USE-2 PgCodecs converts wall-clock time and calendar dates accurately',
    () {
      expect(
        PgCodecs.parseTime('05:30:00'),
        const Duration(hours: 5, minutes: 30),
      );
      expect(
        PgCodecs.formatTime(const Duration(hours: 18, minutes: 5)),
        '18:05:00',
      );
      expect(PgCodecs.formatDate(DateTime.utc(2026, 11, 26)), '2026-11-26');
      expect(PgCodecs.parseDate('2026-11-26'), DateTime.utc(2026, 11, 26));
    },
  );
}

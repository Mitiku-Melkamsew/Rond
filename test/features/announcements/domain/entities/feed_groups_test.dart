import 'package:flutter_test/flutter_test.dart';
import 'package:rond/features/announcements/domain/entities/announcement.dart';
import 'package:rond/features/announcements/domain/entities/feed_item.dart';

FeedItem _i(String id, String? place, int hour) => FeedItem(
  Announcement(
    id: id,
    placeId: place,
    title: id,
    body: '',
    createdAt: DateTime.utc(2026, 12, 9, hour),
  ),
  place,
  false,
);

void main() {
  test(
    'ANN-3 all-places view: Everyone first, then places A to Z, newest first',
    () {
      final groups = groupFeedByPlace([
        _i('a', 'Tanker', 1),
        _i('b', 'Mesmer', 1),
        _i('c', null, 2),
        _i('d', 'Mesmer', 3),
      ]);
      expect(groups.map((g) => g.$1), ['Everyone', 'Mesmer', 'Tanker']);
      expect(groups[1].$2.map((i) => i.announcement.id), ['d', 'b']);
    },
  );
}

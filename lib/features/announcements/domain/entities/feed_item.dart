import 'package:equatable/equatable.dart';

import 'announcement.dart';

class FeedItem extends Equatable {
  const FeedItem(
    this.announcement,
    this.placeName,
    this.canManage, {
    this.isMine = false,
  });

  final Announcement announcement;
  final String? placeName; // null = all places
  final bool canManage;

  /// Posted to a place the signed-in user belongs to or coordinates.
  final bool isMine;

  @override
  List<Object?> get props => [announcement, placeName, canManage, isMine];
}

/// Groups the feed for the "All places" view: announcements to everyone first,
/// then one group per place (A to Z), newest first inside each group.
List<(String, List<FeedItem>)> groupFeedByPlace(List<FeedItem> items) {
  final byPlace = <String, List<FeedItem>>{};
  final everyone = <FeedItem>[];
  for (final i in items) {
    final name = i.placeName;
    if (name == null) {
      everyone.add(i);
    } else {
      (byPlace[name] ??= []).add(i);
    }
  }
  int newest(FeedItem a, FeedItem b) =>
      b.announcement.createdAt.compareTo(a.announcement.createdAt);
  final names = byPlace.keys.toList()
    ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
  return [
    if (everyone.isNotEmpty) ('Everyone', everyone..sort(newest)),
    for (final n in names) (n, byPlace[n]!..sort(newest)),
  ];
}

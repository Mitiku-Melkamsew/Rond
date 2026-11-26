import 'package:equatable/equatable.dart';

import 'announcement.dart';

class FeedItem extends Equatable {
  const FeedItem(this.announcement, this.placeName, this.canManage);

  final Announcement announcement;
  final String? placeName; // null = all places
  final bool canManage;

  @override
  List<Object?> get props => [announcement, placeName, canManage];
}

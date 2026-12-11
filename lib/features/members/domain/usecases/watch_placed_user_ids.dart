import '../repositories/members_repository.dart';

/// Ids of users who belong to at least one place. Used by Add member to tell
/// users with no place from users who are in another place.
class WatchPlacedUserIds {
  WatchPlacedUserIds(this._members);

  final MembersRepository _members;

  Stream<Set<String>> call() =>
      _members.watchMemberships().map((ms) => {for (final m in ms) m.userId});
}

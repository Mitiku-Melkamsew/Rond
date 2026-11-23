import 'member.dart';

abstract interface class MembersRepository {
  Stream<List<AppUser>> watchUsers();
  Stream<List<Membership>> watchMemberships();
}

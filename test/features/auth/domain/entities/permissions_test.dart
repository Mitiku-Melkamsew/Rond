import 'package:flutter_test/flutter_test.dart';
import 'package:rond/features/auth/domain/entities/current_user.dart';
import 'package:rond/features/auth/domain/entities/permissions.dart';

void main() {
  const perms = Permissions();
  const ga = CurrentUser(
    id: 'ga',
    name: 'GA',
    phone: '0911',
    isGeneralAdmin: true,
    coordinatorPlaceIds: {},
  );
  const coord = CurrentUser(
    id: 'c',
    name: 'Coord',
    phone: '0912',
    isGeneralAdmin: false,
    coordinatorPlaceIds: {'p1'},
  );
  const guard = CurrentUser(
    id: 'g',
    name: 'Guard',
    phone: '0913',
    isGeneralAdmin: false,
    coordinatorPlaceIds: {},
  );

  test(
    'NFR-MNT-1 SRS section 6 Permissions matrix & routing policy cover GA, Coordinator, and Guard roles',
    () {
      expect(ga.canManageAnything, isTrue);
      expect(coord.canManageAnything, isTrue);
      expect(guard.canManageAnything, isFalse);

      expect(perms.landingRoute(ga), '/places');
      expect(perms.landingRoute(coord), '/places');
      expect(perms.landingRoute(guard), '/places');

      expect(perms.canSeeManageTab(ga), isTrue);
      expect(perms.canSeeManageTab(coord), isTrue);
      expect(perms.canSeeManageTab(guard), isFalse);
      expect(perms.canAccessManageRoute(coord), isTrue);
      expect(perms.canAccessManageRoute(guard), isFalse);

      expect(perms.canManagePlaces(ga), isTrue);
      expect(perms.canManagePlaces(coord), isFalse);
      expect(perms.canManageUsers(ga), isTrue);
      expect(perms.canManageUsers(coord), isFalse);
      expect(perms.canEditTimeZone(ga), isTrue);
      expect(perms.canEditTimeZone(coord), isFalse);
      expect(perms.canSetCoordinator(ga), isTrue);
      expect(perms.canSetCoordinator(coord), isFalse);

      expect(perms.canEditShift(coord, 'p1'), isTrue);
      expect(perms.canEditShift(coord, 'p2'), isFalse);
      expect(perms.canEditShift(guard, 'p1'), isFalse);
      expect(perms.canManagePlace(ga, 'p2'), isTrue);
      expect(perms.canManagePlace(coord, 'p1'), isTrue);
      expect(perms.canManagePlace(coord, 'p2'), isFalse);
      expect(perms.canManagePlace(guard, 'p1'), isFalse);
      expect(perms.canEditRotation(coord, 'p1'), isTrue);
      expect(perms.canManageMembers(coord, 'p1'), isTrue);

      expect(perms.canPostAnnouncement(ga, null), isTrue);
      expect(perms.canPostAnnouncement(coord, null), isFalse);
      expect(perms.canPostAnnouncement(coord, 'p1'), isTrue);
      expect(perms.canPostAnnouncement(coord, 'p2'), isFalse);
      expect(perms.canPostAnnouncement(guard, 'p1'), isFalse);
    },
  );
}

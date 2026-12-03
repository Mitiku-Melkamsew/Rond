import 'current_user.dart';

/// Mirrors the SRS section 6 matrix and UI route policy.
/// Used ONLY to shape UX and hide controls; Postgres RLS decides authorization.
class Permissions {
  const Permissions();

  bool _manages(CurrentUser u, String placeId) =>
      u.isGeneralAdmin || u.coordinatorPlaceIds.contains(placeId);

  String landingRoute(CurrentUser u) =>
      u.isGeneralAdmin ? '/manage' : '/places';

  bool canSeeManageTab(CurrentUser u) => u.canManageAnything;

  bool canAccessManageRoute(CurrentUser u) => u.canManageAnything;

  bool canManagePlace(CurrentUser u, String placeId) => _manages(u, placeId);

  bool canEditShift(CurrentUser u, String placeId) => _manages(u, placeId);

  bool canEditRotation(CurrentUser u, String placeId) => _manages(u, placeId);

  bool canManageMembers(CurrentUser u, String placeId) => _manages(u, placeId);

  bool canSetCoordinator(CurrentUser u) => u.isGeneralAdmin;

  bool canManagePlaces(CurrentUser u) => u.isGeneralAdmin;

  bool canManageUsers(CurrentUser u) => u.isGeneralAdmin;

  bool canEditTimeZone(CurrentUser u) => u.isGeneralAdmin;

  /// [placeId] null means all places (general admin only).
  bool canPostAnnouncement(CurrentUser u, String? placeId) =>
      placeId == null ? u.isGeneralAdmin : _manages(u, placeId);
}

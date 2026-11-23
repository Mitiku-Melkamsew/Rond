import 'current_user.dart';

/// Mirrors the SRS section 6 matrix. Used ONLY to hide controls; the server (RLS) decides.
class Permissions {
  const Permissions();

  bool _manages(CurrentUser u, String placeId) =>
      u.isGeneralAdmin || u.coordinatorPlaceIds.contains(placeId);

  bool canEditShift(CurrentUser u, String placeId) => _manages(u, placeId);
  bool canEditRotation(CurrentUser u, String placeId) => _manages(u, placeId);
  bool canManageMembers(CurrentUser u, String placeId) => _manages(u, placeId);
  bool canSetCoordinator(CurrentUser u) => u.isGeneralAdmin;
  bool canManagePlaces(CurrentUser u) => u.isGeneralAdmin;
  bool canManageUsers(CurrentUser u) => u.isGeneralAdmin;

  /// [placeId] null means all places (general admin only).
  bool canPostAnnouncement(CurrentUser u, String? placeId) =>
      placeId == null ? u.isGeneralAdmin : _manages(u, placeId);
}

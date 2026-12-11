import 'package:supabase_flutter/supabase_flutter.dart';

abstract interface class MembersRemoteDataSource {
  Future<void> addMember({
    required String placeId,
    required String userId,
    required bool isGuard,
    bool isCoordinator = false,
    int? rotationOrder,
  });

  Future<List<dynamic>> updateMembership({
    required String id,
    required bool isGuard,
    required bool isCoordinator,
    int? rotationOrder,
    String? fixedSlotId,
  });

  Future<List<dynamic>> removeMember(String membershipId);

  Future<List<dynamic>> setRotationOrder(String membershipId, int? order);

  Future<void> createUser({
    required String firstName,
    required String lastName,
    required String fullName,
    required String phone,
    required bool hasSmartphone,
    String? password,
    bool isGeneralAdmin = false,
  });

  Future<List<dynamic>> updateUser({
    required String userId,
    required String firstName,
    required String lastName,
    required String fullName,
    required String phone,
    required bool hasSmartphone,
    required bool isGeneralAdmin,
    required bool isActive,
  });

  Future<void> resetPassword({
    required String userId,
    required String password,
  });

  Future<List<dynamic>> setUserActive({
    required String userId,
    required bool active,
  });

  Future<void> setUserAvailability({
    required String userId,
    DateTime? until,
    String? reason,
  }) async {}
}

class SupabaseMembersRemoteDataSource implements MembersRemoteDataSource {
  SupabaseMembersRemoteDataSource(this._client);
  final SupabaseClient _client;

  @override
  Future<void> addMember({
    required String placeId,
    required String userId,
    required bool isGuard,
    bool isCoordinator = false,
    int? rotationOrder,
  }) => _client.from('memberships').insert({
    'place_id': placeId,
    'user_id': userId,
    'is_guard': isGuard,
    'is_coordinator': isCoordinator,
    'rotation_order': rotationOrder,
  });

  @override
  Future<List<dynamic>> updateMembership({
    required String id,
    required bool isGuard,
    required bool isCoordinator,
    int? rotationOrder,
    String? fixedSlotId,
  }) => _client
      .from('memberships')
      .update({
        'is_guard': isGuard,
        'is_coordinator': isCoordinator,
        'rotation_order': rotationOrder,
        'fixed_slot_id': fixedSlotId,
      })
      .eq('id', id)
      .select('id');

  @override
  Future<List<dynamic>> removeMember(String membershipId) =>
      _client.from('memberships').delete().eq('id', membershipId).select('id');

  @override
  Future<List<dynamic>> setRotationOrder(String membershipId, int? order) =>
      _client
          .from('memberships')
          .update({'rotation_order': order})
          .eq('id', membershipId)
          .select('id');

  @override
  Future<void> createUser({
    required String firstName,
    required String lastName,
    required String fullName,
    required String phone,
    required bool hasSmartphone,
    String? password,
    bool isGeneralAdmin = false,
  }) => _client.functions.invoke(
    'create-user',
    body: {
      'first_name': firstName,
      'last_name': lastName,
      'name': fullName,
      'phone': phone,
      'has_smartphone': hasSmartphone,
      'password': ?password,
      'is_general_admin': isGeneralAdmin,
    },
  );

  @override
  Future<List<dynamic>> updateUser({
    required String userId,
    required String firstName,
    required String lastName,
    required String fullName,
    required String phone,
    required bool hasSmartphone,
    required bool isGeneralAdmin,
    required bool isActive,
  }) async {
    // The Edge Function saves the profile and keeps the sign-in email in step with
    // the phone number. A plain table update would leave the old number as the login.
    await _client.functions.invoke(
      'update-user',
      body: {
        'user_id': userId,
        'first_name': firstName,
        'last_name': lastName,
        'name': fullName,
        'phone': phone,
        'has_smartphone': hasSmartphone,
        'is_general_admin': isGeneralAdmin,
        'is_active': isActive,
      },
    );
    return [
      {'id': userId},
    ];
  }

  @override
  Future<void> resetPassword({
    required String userId,
    required String password,
  }) => _client.functions.invoke(
    'reset-password',
    body: {'user_id': userId, 'password': password},
  );

  @override
  Future<List<dynamic>> setUserActive({
    required String userId,
    required bool active,
  }) => _client
      .from('users')
      .update({'is_active': active})
      .eq('id', userId)
      .select('id');

  @override
  Future<void> setUserAvailability({
    required String userId,
    DateTime? until,
    String? reason,
  }) => _client.rpc(
    'set_user_availability',
    params: {
      'p_user_id': userId,
      'p_until': until?.toUtc().toIso8601String(),
      'p_reason': reason,
    },
  );
}

import 'package:flutter_test/flutter_test.dart';
import 'package:rond/features/members/domain/entities/app_user.dart';
import 'package:rond/features/members/domain/entities/user_admin_item.dart';
import 'package:rond/features/members/presentation/blocs/admin_users_state.dart';

AppUser _u(String id, String name) => AppUser(
  id: id,
  name: name,
  phone: id,
  isGeneralAdmin: false,
  hasSmartphone: true,
  isActive: true,
);

void main() {
  test(
    'USR-1 users are grouped by place, multi-place users appear in each, no-place last',
    () {
      final state = AdminUsersState(
        loading: false,
        items: [
          UserAdminItem(_u('1', 'Adane'), 0, placeNames: const ['Mesmer']),
          UserAdminItem(_u('2', 'Hana'), 0, placeNames: const ['Kebtochu']),
          UserAdminItem(
            _u('3', 'Dawit'),
            0,
            placeNames: const ['Kebtochu', 'Mesmer'],
          ),
          UserAdminItem(_u('4', 'Abel'), 0),
        ],
      );
      final g = state.groups;
      expect(g.map((e) => e.title), ['Kebtochu', 'Mesmer', 'No place']);
      expect(g[0].items.map((e) => e.user.id), ['2', '3']);
      expect(g[1].items.map((e) => e.user.id), ['1', '3']);
      expect(g[2].items.map((e) => e.user.id), ['4']);
    },
  );
}

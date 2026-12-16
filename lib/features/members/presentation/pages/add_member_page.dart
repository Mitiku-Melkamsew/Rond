import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_filter_chips.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/app_tile.dart';
import '../../../../core/widgets/grouped_card.dart';
import '../../../../core/widgets/guard_avatar.dart';
import '../../../../core/widgets/info_banner.dart';
import '../../../../core/widgets/skeleton_card.dart';
import '../../../auth/domain/entities/permissions.dart';
import '../../../auth/presentation/blocs/auth_bloc.dart';
import '../../../auth/presentation/blocs/auth_state.dart';
import '../../../sync/presentation/widgets/online_builder.dart';
import '../blocs/add_member_bloc.dart';
import '../blocs/add_member_event.dart';
import '../blocs/add_member_state.dart';

/// MEM-1: add existing users to this place. Only the general admin can make them coordinator (MEM-3).
class AddMemberPage extends StatelessWidget {
  const AddMemberPage({super.key, required this.placeId});
  final String placeId;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<AddMemberBloc>()..add(AddMemberStarted(placeId)),
    child: const _AddMemberView(),
  );
}

class _AddMemberView extends StatelessWidget {
  const _AddMemberView();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthBloc>().state;
    final canAssignCoord =
        auth is Authenticated && sl<Permissions>().canSetCoordinator(auth.user);

    return BlocConsumer<AddMemberBloc, AddMemberState>(
      listener: (context, s) {
        if (s.done) context.pop();
      },
      builder: (context, s) {
        if (s.loading) {
          return const AppPage(title: 'Add member', children: [SkeletonList()]);
        }
        final shown = s.filteredUsers;
        return AppPage(
          title: 'Add member',
          bottom: OnlineBuilder(
            builder: (_, online) => FilledButton(
              onPressed: s.busy || !online || s.selectedIds.isEmpty
                  ? null
                  : () => context.read<AddMemberBloc>().add(
                      AddMemberSubmitted(canAssignCoordinator: canAssignCoord),
                    ),
              child: Text(
                s.selectedIds.isEmpty ? 'Add' : 'Add ${s.selectedIds.length}',
              ),
            ),
          ),
          children: [
            const OfflineBanner(),
            if (s.error != null) InfoBanner(s.error!, tone: Tone.danger),
            AppFilterChips<AddMemberFilter>(
              expand: true,
              selected: s.filter,
              options: const [
                AppFilterOption(
                  value: AddMemberFilter.noPlace,
                  label: 'No place',
                ),
                AppFilterOption(
                  value: AddMemberFilter.otherPlace,
                  label: 'In another place',
                ),
              ],
              onSelected: (v) =>
                  context.read<AddMemberBloc>().add(AddMemberFilterChanged(v)),
            ),
            AppTextField(
              label: 'Search users',
              asSearch: true,
              onChanged: (v) =>
                  context.read<AddMemberBloc>().add(AddMemberSearchChanged(v)),
            ),
            if (shown.isEmpty)
              Text(
                'No users to add.',
                style: context.text.bodyMedium?.copyWith(
                  color: context.colors.muted,
                ),
              )
            else
              GroupedCard(
                children: [
                  for (final u in shown)
                    AppTile(
                      onTap: () => context.read<AddMemberBloc>().add(
                        AddMemberUserToggled(u.id),
                      ),
                      leading: GuardAvatar(name: u.displayName),
                      title: u.displayName,
                      subtitle: u.phone,
                      trailing: Checkbox(
                        value: s.selectedIds.contains(u.id),
                        onChanged: (_) => context.read<AddMemberBloc>().add(
                          AddMemberUserToggled(u.id),
                        ),
                      ),
                    ),
                ],
              ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Guard'),
              value: s.asGuard,
              onChanged: (v) => context.read<AddMemberBloc>().add(
                AddMemberGuardRoleToggled(v ?? true),
              ),
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                'Coordinator${canAssignCoord ? '' : ' (general admin only)'}',
              ),
              value: s.asCoordinator && canAssignCoord,
              onChanged: canAssignCoord
                  ? (v) => context.read<AddMemberBloc>().add(
                      AddMemberCoordinatorRoleToggled(v ?? false),
                    )
                  : null,
            ),
          ],
        );
      },
    );
  }
}

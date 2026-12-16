import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/injection.dart';
import '../../../../core/text/name_casing.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/app_tile.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/guard_avatar.dart';
import '../../../../core/widgets/prompt_dialog.dart';
import '../../../../core/widgets/section_label.dart';
import '../../../../core/widgets/skeleton_card.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../../sync/presentation/widgets/online_builder.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/entities/user_admin_item.dart';
import '../blocs/admin_users_bloc.dart';
import '../blocs/admin_users_event.dart';
import '../blocs/admin_users_state.dart';
import '../widgets/edit_user_dialog.dart';

/// USR-1, AUTH-4: general admin adds/edits users, resets passwords, and toggles availability.
class AdminUsersPage extends StatelessWidget {
  const AdminUsersPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<AdminUsersBloc>()..add(const AdminUsersStarted()),
    child: const _AdminUsersView(),
  );
}

class _AdminUsersView extends StatelessWidget {
  const _AdminUsersView();

  @override
  Widget build(
    BuildContext context,
  ) => BlocConsumer<AdminUsersBloc, AdminUsersState>(
    listener: (context, s) {
      final msg = s.feedback;
      if (msg != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(msg),
            backgroundColor: s.isError ? context.colors.danger : null,
          ),
        );
        context.read<AdminUsersBloc>().add(const AdminUsersFeedbackCleared());
      }
      final affected = s.affectedRows;
      if (affected != null) {
        context.read<AdminUsersBloc>().add(const AdminUsersFeedbackCleared());
        context.push('/affected', extra: affected);
      }
    },
    builder: (context, s) {
      if (s.loading) {
        return const AppPage(title: 'Users', children: [SkeletonList()]);
      }
      final now = nowUtc();
      return AppPage(
        title: 'Users',
        bottom: FilledButton.icon(
          icon: const Icon(Icons.add),
          label: const Text('Add user'),
          onPressed: () =>
              ensureOnline(context) ? context.push('/manage/users/add') : null,
        ),
        children: [
          const OfflineBanner(),
          AppTextField(
            label: 'Search by name or phone',
            asSearch: true,
            onChanged: (v) =>
                context.read<AdminUsersBloc>().add(AdminUsersQueryChanged(v)),
          ),
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: Text('All (${s.items.length})'),
                selected: s.filter == UserFilter.all,
                onSelected: (_) => context.read<AdminUsersBloc>().add(
                  const AdminUsersFilterChanged(UserFilter.all),
                ),
              ),
              ChoiceChip(
                label: Text(
                  'Active accounts (${s.items.where((i) => i.user.isActive).length})',
                ),
                selected: s.filter == UserFilter.active,
                onSelected: (_) => context.read<AdminUsersBloc>().add(
                  const AdminUsersFilterChanged(UserFilter.active),
                ),
              ),
              ChoiceChip(
                label: Text(
                  'Disabled accounts (${s.items.where((i) => !i.user.isActive).length})',
                ),
                selected: s.filter == UserFilter.inactive,
                onSelected: (_) => context.read<AdminUsersBloc>().add(
                  const AdminUsersFilterChanged(UserFilter.inactive),
                ),
              ),
            ],
          ),
          for (final g in s.groups) ...[
            SectionLabel('${g.title} (${g.items.length})'),
            for (final i in g.items) _userCard(context, i, now),
          ],
        ],
      );
    },
  );

  Widget _userCard(
    BuildContext context,
    UserAdminItem i,
    DateTime now,
  ) => AppCard(
    onTap: () => _editUser(context, i.user),
    child: Row(
      children: [
        GuardAvatar(name: i.user.displayName),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                i.user.displayName,
                style: context.text.titleMedium?.copyWith(
                  color: i.user.isActive ? null : context.colors.muted,
                  decoration: i.user.isActive
                      ? null
                      : TextDecoration.lineThrough,
                ),
              ),
              Text(
                i.upcomingShifts > 0
                    ? '${i.user.phone} · ${i.upcomingShifts} upcoming'
                    : i.user.phone,
                style: context.text.bodyMedium?.copyWith(
                  color: context.colors.muted,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  StatusChip(
                    i.user.hasSmartphone ? 'Smartphone' : 'Basic phone',
                    tone: i.user.hasSmartphone ? Tone.success : Tone.neutral,
                  ),
                  if (i.user.isGeneralAdmin)
                    const StatusChip('Admin', tone: Tone.primary),
                  if (!i.user.isActive)
                    const StatusChip('Account disabled', tone: Tone.neutral),
                  if (i.user.isUnavailableAt(now))
                    const StatusChip('Unavailable', tone: Tone.warning),
                ],
              ),
            ],
          ),
        ),
        Switch(
          value: i.user.isActive && !i.user.isUnavailableAt(now),
          onChanged: i.user.isActive
              ? (available) => _toggleAvailability(context, i, available, now)
              : null,
        ),
        PopupMenuButton<String>(
          onSelected: (v) => _act(context, v, i),
          itemBuilder: (_) => [
            const PopupMenuItem(value: 'edit', child: Text('Edit details')),
            if (i.user.hasSmartphone)
              const PopupMenuItem(
                value: 'reset',
                child: Text('Reset password'),
              ),
            PopupMenuItem(
              value: 'active',
              child: Text(
                i.user.isActive ? 'Deactivate account' : 'Reactivate account',
              ),
            ),
          ],
        ),
      ],
    ),
  );

  Future<void> _act(
    BuildContext context,
    String action,
    UserAdminItem i,
  ) async {
    if (action == 'edit') {
      await _editUser(context, i.user);
      return;
    }
    if (action == 'reset') {
      if (!ensureOnline(context)) return;
      final predicted = NameCasing.predictInitialPassword(
        firstName: i.user.resolvedFirstName,
        phone: i.user.phone,
      );
      final pw = await promptDialog(
        context,
        title: 'Reset password for ${i.user.displayName}?',
        label: 'New password',
        initial: predicted,
        obscure: true,
        helper: 'Default pattern: $predicted (tell them in person or by call).',
      );
      if (pw != null && context.mounted) {
        context.read<AdminUsersBloc>().add(
          AdminUserPasswordReset(userId: i.user.id, password: pw),
        );
      }
      return;
    }
    await _toggleActive(context, i);
  }

  Future<void> _toggleActive(BuildContext context, UserAdminItem i) async {
    if (!ensureOnline(context)) return;
    if (!i.user.isActive) {
      context.read<AdminUsersBloc>().add(
        AdminUserActiveUpdated(item: i, active: true),
      );
      return;
    }
    final ok = await confirmDialog(
      context,
      title: 'Deactivate ${i.user.displayName} account?',
      message: i.upcomingShifts > 0
          ? 'They have ${i.upcomingShifts} upcoming shifts. Their existing shifts stay visible until replaced, and future rotations skip them.'
          : 'They will be unable to sign in and will be skipped by future rotations and pickers.',
      confirmLabel: 'Deactivate account',
      danger: true,
    );
    if (!ok || !context.mounted) return;
    context.read<AdminUsersBloc>().add(
      AdminUserActiveUpdated(item: i, active: false),
    );
  }

  Future<void> _toggleAvailability(
    BuildContext context,
    UserAdminItem item,
    bool available,
    DateTime now,
  ) async {
    if (!ensureOnline(context)) return;

    DateTime? until;
    if (!available) {
      final ok = await confirmDialog(
        context,
        title: 'Mark ${item.user.displayName} unavailable?',
        message: item.upcomingShifts > 0
            ? 'They have ${item.upcomingShifts} upcoming shifts. Their existing shifts stay visible as Unavailable until replaced, and future rotations skip them.'
            : 'They will be skipped by future rotations and guard pickers until they are available again.',
        confirmLabel: 'Continue',
        danger: true,
      );
      if (!ok || !context.mounted) return;

      until = await showModalBottomSheet<DateTime>(
        context: context,
        builder: (ctx) => AppSheet(
          title: 'Unavailable until',
          children: [
            AppTile(
              title: 'Tomorrow',
              onTap: () => Navigator.pop(ctx, now.add(const Duration(days: 1))),
            ),
            AppTile(
              title: 'In 3 days',
              onTap: () => Navigator.pop(ctx, now.add(const Duration(days: 3))),
            ),
            AppTile(
              title: 'In 1 week',
              onTap: () => Navigator.pop(ctx, now.add(const Duration(days: 7))),
            ),
            AppTile(
              title: 'Until further notice',
              onTap: () => Navigator.pop(ctx, AppUser.unavailableForever),
            ),
          ],
        ),
      );
      if (until == null || !context.mounted) return;
    }

    context.read<AdminUsersBloc>().add(
      AdminUserAvailabilityUpdated(userId: item.user.id, until: until),
    );
  }

  Future<void> _editUser(BuildContext context, AppUser user) async {
    if (!ensureOnline(context)) return;
    await showDialog<void>(
      context: context,
      builder: (_) => EditUserDialog(user: user),
    );
  }
}

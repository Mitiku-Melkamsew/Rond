import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/injection.dart';
import '../../../../core/result/result.dart';
import '../../../../core/text/name_casing.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/util/run_action.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/info_banner.dart';
import '../../../../core/widgets/prompt_dialog.dart';
import '../../../sync/presentation/widgets/online_builder.dart';
import '../../../schedule/domain/entities/affected_guard.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/entities/user_admin_item.dart';
import '../../domain/usecases/reset_password.dart';
import '../../domain/usecases/set_user_active.dart';
import '../blocs/user_form_bloc.dart';
import '../blocs/user_form_event.dart';
import '../blocs/user_form_state.dart';

class EditUserPage extends StatelessWidget {
  const EditUserPage({super.key, required this.item});

  final UserAdminItem item;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<UserFormBloc>(),
    child: _EditUserForm(item: item),
  );
}

class _EditUserForm extends StatefulWidget {
  const _EditUserForm({required this.item});

  final UserAdminItem item;

  @override
  State<_EditUserForm> createState() => _EditUserFormState();
}

class _EditUserFormState extends State<_EditUserForm> {
  UserAdminItem get _item => widget.item;
  AppUser get _user => _item.user;

  late final _first = TextEditingController(
    text: NameCasing.titleCase(_user.resolvedFirstName),
  );
  late final _last = TextEditingController(
    text: NameCasing.titleCase(_user.resolvedLastName),
  );
  late final _phone = TextEditingController(text: _user.phone);
  late bool _smartphone = _user.hasSmartphone;
  late bool _admin = _user.isGeneralAdmin;
  late bool _active = _user.isActive;

  @override
  void dispose() {
    _first.dispose();
    _last.dispose();
    _phone.dispose();
    super.dispose();
  }

  void _save(BuildContext context) {
    context.read<UserFormBloc>().add(
      UserEditSubmitted(
        userId: _user.id,
        firstName: _first.text,
        lastName: _last.text,
        phone: _phone.text,
        hasSmartphone: _smartphone,
        isGeneralAdmin: _admin,
        isActive: _active,
      ),
    );
  }

  Future<void> _resetPassword(BuildContext context) async {
    if (!ensureOnline(context)) return;
    final predicted = NameCasing.predictInitialPassword(
      firstName: _user.resolvedFirstName,
      phone: _user.phone,
    );
    final password = await promptDialog(
      context,
      title: 'Reset password',
      label: 'New password',
      initial: predicted,
      obscure: true,
      helper: 'Default: $predicted. Tell them in person or by call.',
    );
    if (password == null || !context.mounted) return;

    final result = await sl<ResetPassword>()(
      userId: _user.id,
      password: password,
    );
    if (!context.mounted) return;
    switch (result) {
      case Ok<void>():
        _showFeedback(context, 'Password changed');
      case Err<void>(:final failure):
        _showFeedback(context, failureText(failure), isError: true);
    }
  }

  Future<void> _setActive(BuildContext context, bool active) async {
    if (_active == active || !ensureOnline(context)) return;
    if (!active) {
      final ok = await confirmDialog(
        context,
        title: 'Deactivate ${_user.displayName}?',
        message: _item.upcomingShifts > 0
            ? 'They have ${_item.upcomingShifts} upcoming shifts. Existing shifts stay visible until replaced.'
            : 'They will be unable to sign in.',
        confirmLabel: 'Deactivate',
        danger: true,
      );
      if (!ok || !context.mounted) return;
    }

    final result = await sl<SetUserActive>()(userId: _user.id, active: active);
    if (!context.mounted) return;
    switch (result) {
      case Ok<void>():
        setState(() => _active = active);
        if (!active && _item.upcomingShifts > 0) {
          context.push(
            '/affected',
            extra: [
              AffectedRow(
                name: _user.displayName,
                phone: _user.phone,
                description:
                    'Account deactivated, ${_item.upcomingShifts} upcoming shifts still assigned',
              ),
            ],
          );
        } else {
          _showFeedback(
            context,
            active ? 'Account reactivated' : 'Account deactivated',
          );
        }
      case Err<void>(:final failure):
        _showFeedback(context, failureText(failure), isError: true);
    }
  }

  void _showFeedback(
    BuildContext context,
    String message, {
    bool isError = false,
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? context.colors.danger : null,
      ),
    );
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocConsumer<UserFormBloc, UserFormState>(
    listener: (context, s) {
      if (s.updated) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('User updated')));
        context.pop();
      }
    },
    builder: (context, s) => AppPage(
      title: _user.displayName,
      headingSubtitle: 'Edit user',
      bottom: OnlineBuilder(
        builder: (_, online) => FilledButton(
          onPressed: s.busy || !online ? null : () => _save(context),
          child: const Text('Save changes'),
        ),
      ),
      children: [
        const OfflineBanner(),
        if (s.error != null) InfoBanner(s.error!, tone: Tone.danger),
        AppTextField(label: 'First name', controller: _first),
        AppTextField(label: 'Last name', controller: _last),
        AppTextField(
          label: 'Phone number',
          controller: _phone,
          keyboard: TextInputType.phone,
        ),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Has a smartphone'),
          value: _smartphone,
          onChanged: s.busy
              ? null
              : (v) => setState(() {
                  _smartphone = v ?? true;
                  if (!_smartphone) _admin = false;
                }),
        ),
        if (_smartphone)
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('General admin'),
            value: _admin,
            onChanged: s.busy
                ? null
                : (v) => setState(() => _admin = v ?? false),
          ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Account active'),
          subtitle: Text(_active ? 'Can sign in' : 'Cannot sign in'),
          value: _active,
          onChanged: s.busy ? null : (value) => _setActive(context, value),
        ),
        if (_smartphone)
          OutlinedButton.icon(
            onPressed: s.busy ? null : () => _resetPassword(context),
            icon: const Icon(Icons.lock_reset),
            label: const Text('Reset password'),
          ),
        if (_active)
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Deactivate account', style: context.text.titleMedium),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'They will not be able to sign in. Availability is separate.',
                  style: context.text.bodySmall?.copyWith(
                    color: context.colors.muted,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: context.colors.danger,
                    foregroundColor: onColor(context.colors.danger),
                  ),
                  onPressed: s.busy ? null : () => _setActive(context, false),
                  child: const Text('Deactivate'),
                ),
              ],
            ),
          ),
      ],
    ),
  );
}

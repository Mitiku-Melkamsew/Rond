import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/injection.dart';
import '../../../../core/text/name_casing.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/info_banner.dart';
import '../../../sync/presentation/widgets/online_builder.dart';
import '../blocs/user_form_bloc.dart';
import '../blocs/user_form_event.dart';
import '../blocs/user_form_state.dart';

/// USR-1, AUTH-3, AUTH-5: only a general admin creates users.
class AddUserPage extends StatelessWidget {
  const AddUserPage({super.key});

  @override
  Widget build(BuildContext context) =>
      BlocProvider(create: (_) => sl<UserFormBloc>(), child: const _Form());
}

class _Form extends StatefulWidget {
  const _Form();

  @override
  State<_Form> createState() => _FormState();
}

class _FormState extends State<_Form> {
  final _first = TextEditingController();
  final _last = TextEditingController();
  final _phone = TextEditingController();
  final _customPassword = TextEditingController();
  bool _smartphone = true;
  bool _admin = false;
  bool _customizePassword = false;

  @override
  void dispose() {
    _first.dispose();
    _last.dispose();
    _phone.dispose();
    _customPassword.dispose();
    super.dispose();
  }

  String get _predicted => NameCasing.predictInitialPassword(
    firstName: _first.text,
    phone: _phone.text,
  );

  void _submit(BuildContext context) {
    final usedPassword = _smartphone
        ? (_customizePassword ? _customPassword.text : _predicted)
        : null;
    context.read<UserFormBloc>().add(
      UserCreateSubmitted(
        firstName: _first.text,
        lastName: _last.text,
        phone: _phone.text,
        hasSmartphone: _smartphone,
        password: usedPassword,
        isGeneralAdmin: _smartphone && _admin,
      ),
    );
  }

  Future<void> _showCreatedDialog(
    BuildContext context,
    String createdPw,
  ) async {
    final fullName = NameCasing.titleCase('${_first.text} ${_last.text}');
    final digits = _phone.text.replaceAll(RegExp(r'\D'), '');
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('User created'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(fullName, style: context.text.titleMedium),
            Text('Phone: $digits'),
            if (_smartphone && createdPw.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                'First-time password: $createdPw',
                style: context.text.titleMedium,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Share this password with them so they can sign in.',
                style: context.text.bodySmall?.copyWith(
                  color: context.colors.muted,
                ),
              ),
            ],
          ],
        ),
        actions: [
          if (_smartphone && createdPw.isNotEmpty)
            TextButton.icon(
              icon: const Icon(Icons.copy),
              label: const Text('Copy'),
              onPressed: () {
                Clipboard.setData(
                  ClipboardData(text: 'Phone: $digits\nPassword: $createdPw'),
                );
                ScaffoldMessenger.of(ctx).showSnackBar(
                  const SnackBar(content: Text('Copied login details')),
                );
              },
            ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Done'),
          ),
        ],
      ),
    );
    if (context.mounted) context.pop();
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocConsumer<UserFormBloc, UserFormState>(
    listener: (context, s) {
      final pw = s.createdPassword;
      if (pw != null) _showCreatedDialog(context, pw);
    },
    builder: (context, s) => AppPage(
      title: 'Add user',
      bottom: OnlineBuilder(
        builder: (_, online) => FilledButton(
          onPressed: s.busy || !online ? null : () => _submit(context),
          child: const Text('Create user'),
        ),
      ),
      children: [
        const OfflineBanner(),
        if (s.error != null) InfoBanner(s.error!, tone: Tone.danger),
        AppTextField(
          label: 'First name',
          controller: _first,
          onChanged: (_) => setState(() {}),
        ),
        AppTextField(
          label: 'Last name',
          controller: _last,
          onChanged: (_) => setState(() {}),
        ),
        AppTextField(
          label: 'Phone number',
          controller: _phone,
          keyboard: TextInputType.phone,
          onChanged: (_) => setState(() {}),
        ),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Has a smartphone'),
          value: _smartphone,
          onChanged: (v) => setState(() {
            _smartphone = v ?? true;
            if (!_smartphone) _admin = false;
          }),
        ),
        if (_smartphone) ...[
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('General admin'),
            subtitle: const Text('Full control across all places and users'),
            value: _admin,
            onChanged: (v) => setState(() => _admin = v ?? false),
          ),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'First-time password: ${_predicted.isEmpty ? 'enter first name & phone' : _predicted}',
                  style: context.text.titleMedium,
                ),
                Text(
                  'Predictable default: first name + last 4 phone digits.',
                  style: context.text.bodySmall?.copyWith(
                    color: context.colors.muted,
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Use custom password instead'),
                  value: _customizePassword,
                  onChanged: (v) => setState(() => _customizePassword = v),
                ),
                if (_customizePassword)
                  AppTextField(
                    label: 'Custom password (at least 6 characters)',
                    controller: _customPassword,
                    obscure: true,
                  ),
              ],
            ),
          ),
        ] else
          Text(
            'Guards with a basic phone have no login and need no password.',
            style: context.text.bodyMedium?.copyWith(
              color: context.colors.muted,
            ),
          ),
      ],
    ),
  );
}

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../sync/presentation/widgets/online_builder.dart';
import '../blocs/account_bloc.dart';
import '../blocs/account_event.dart';
import '../blocs/account_state.dart';

class ChangePasswordPage extends StatelessWidget {
  const ChangePasswordPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<AccountBloc>()..add(const AccountStarted()),
    child: const _ChangePasswordView(),
  );
}

class _ChangePasswordView extends StatefulWidget {
  const _ChangePasswordView();

  @override
  State<_ChangePasswordView> createState() => _ChangePasswordViewState();
}

class _ChangePasswordViewState extends State<_ChangePasswordView> {
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _repeat = TextEditingController();

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _repeat.dispose();
    super.dispose();
  }

  bool get _canSubmit =>
      _current.text.isNotEmpty &&
      _next.text.length >= 8 &&
      _repeat.text == _next.text;

  @override
  Widget build(BuildContext context) => BlocConsumer<AccountBloc, AccountState>(
    listener: (context, s) {
      if (s.saved) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Password changed')));
        context.read<AccountBloc>().add(const AccountFeedbackCleared());
        if (context.mounted && (GoRouter.maybeOf(context)?.canPop() ?? false)) {
          context.pop();
        }
      }
    },
    builder: (context, s) {
      final c = context.colors;
      final mismatch =
          _repeat.text.isNotEmpty && _repeat.text != _next.text
          ? 'Passwords do not match.'
          : null;

      return OnlineBuilder(
        builder: (context, online) => AppPage(
          title: 'Change password',
          bottom: SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: !_canSubmit || s.busy || !online
                  ? null
                  : () => context.read<AccountBloc>().add(
                      AccountPasswordSubmitted(
                        _next.text,
                        currentPassword: _current.text,
                      ),
                    ),
              child: Text(s.busy ? 'Saving…' : 'Change password'),
            ),
          ),
          children: [
            AppTextField(
              label: 'Current password',
              controller: _current,
              obscure: true,
              labelAbove: true,
              errorText: s.fieldError,
              forceErrorBorder: s.fieldError != null,
              onChanged: (_) => setState(() {}),
            ),
            AppTextField(
              label: 'New password',
              controller: _next,
              obscure: true,
              labelAbove: true,
              onChanged: (_) => setState(() {}),
            ),
            AppTextField(
              label: 'Repeat new password',
              controller: _repeat,
              obscure: true,
              labelAbove: true,
              errorText: mismatch,
              forceErrorBorder: mismatch != null,
              onChanged: (_) => setState(() {}),
            ),
            Text(
              'At least 8 characters.',
              style: context.text.bodyMedium?.copyWith(color: c.muted),
            ),
          ],
        ),
      );
    },
  );
}

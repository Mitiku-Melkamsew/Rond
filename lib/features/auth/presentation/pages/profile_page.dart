import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/gap.dart';
import '../../../../core/widgets/guard_avatar.dart';
import '../../../../core/widgets/skeleton_card.dart';
import '../../../sync/presentation/widgets/online_builder.dart';
import '../blocs/account_bloc.dart';
import '../blocs/account_event.dart';
import '../blocs/account_state.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<AccountBloc>()..add(const AccountStarted()),
    child: const _ProfileView(),
  );
}

class _ProfileView extends StatefulWidget {
  const _ProfileView();

  @override
  State<_ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<_ProfileView> {
  final _first = TextEditingController();
  final _last = TextEditingController();
  final _phone = TextEditingController();
  bool _seeded = false;
  String _origFirst = '';
  String _origLast = '';
  String _origPhone = '';

  @override
  void dispose() {
    _first.dispose();
    _last.dispose();
    _phone.dispose();
    super.dispose();
  }

  bool get _dirty =>
      _first.text.trim() != _origFirst ||
      _last.text.trim() != _origLast ||
      _phone.text.replaceAll(RegExp(r'\D'), '') !=
          _origPhone.replaceAll(RegExp(r'\D'), '');

  @override
  Widget build(BuildContext context) => BlocConsumer<AccountBloc, AccountState>(
    listener: (context, s) {
      if (s.saved) {
        context.read<AccountBloc>().add(const AccountFeedbackCleared());
        if (context.mounted && (GoRouter.maybeOf(context)?.canPop() ?? false)) {
          context.pop();
        }
      }
    },
    builder: (context, s) {
      if (s.loading) {
        return const AppPage(title: 'Profile', children: [SkeletonList()]);
      }
      final user = s.data?.user;
      if (user == null) return const AppPage(title: 'Profile', children: []);
      if (!_seeded) {
        _seeded = true;
        _origFirst = user.resolvedFirstName;
        _origLast = user.resolvedLastName;
        _origPhone = user.phone;
        _first.text = _origFirst;
        _last.text = _origLast;
        _phone.text = _origPhone;
      }

      final c = context.colors;
      final previewName = '${_first.text.trim()} ${_last.text.trim()}'.trim();

      return OnlineBuilder(
        builder: (context, online) => AppPage(
          title: 'Profile',
          bottom: SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: !_dirty || s.busy || !online
                  ? null
                  : () => context.read<AccountBloc>().add(
                      AccountProfileSubmitted(
                        firstName: _first.text,
                        lastName: _last.text,
                        phone: _phone.text,
                      ),
                    ),
              child: Text(s.busy ? 'Saving…' : 'Save changes'),
            ),
          ),
          children: [
            Center(
              child: GuardAvatar(
                name: previewName.isEmpty ? user.displayName : previewName,
                size: 72,
              ),
            ),
            Gap.xs,
            AppTextField(
              label: 'First name',
              controller: _first,
              labelAbove: true,
              onChanged: (_) => setState(() {}),
            ),
            AppTextField(
              label: 'Last name',
              controller: _last,
              labelAbove: true,
              onChanged: (_) => setState(() {}),
            ),
            AppTextField(
              label: 'Phone number',
              controller: _phone,
              keyboard: TextInputType.phone,
              labelAbove: true,
              errorText: s.fieldError,
              forceErrorBorder: s.fieldError != null,
              onChanged: (_) => setState(() {}),
            ),
            Text(
              'Your phone number is how you sign in, and how coordinators call you.',
              style: context.text.bodyMedium?.copyWith(color: c.muted),
            ),
          ],
        ),
      );
    },
  );
}

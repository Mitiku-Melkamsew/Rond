import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/injection.dart';
import '../../../../core/text/name_casing.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/info_banner.dart';
import '../../domain/entities/app_user.dart';
import '../blocs/user_form_bloc.dart';
import '../blocs/user_form_event.dart';
import '../blocs/user_form_state.dart';

class EditUserDialog extends StatelessWidget {
  const EditUserDialog({super.key, required this.user});
  final AppUser user;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<UserFormBloc>(),
    child: _EditUserDialogView(user: user),
  );
}

class _EditUserDialogView extends StatefulWidget {
  const _EditUserDialogView({required this.user});
  final AppUser user;

  @override
  State<_EditUserDialogView> createState() => _EditUserDialogViewState();
}

class _EditUserDialogViewState extends State<_EditUserDialogView> {
  late final _first = TextEditingController(
    text: NameCasing.titleCase(widget.user.resolvedFirstName),
  );
  late final _last = TextEditingController(
    text: NameCasing.titleCase(widget.user.resolvedLastName),
  );
  late final _phone = TextEditingController(text: widget.user.phone);
  late bool _smartphone = widget.user.hasSmartphone;
  late bool _admin = widget.user.isGeneralAdmin;

  @override
  void dispose() {
    _first.dispose();
    _last.dispose();
    _phone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      BlocConsumer<UserFormBloc, UserFormState>(
        listener: (context, s) {
          if (s.updated) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(const SnackBar(content: Text('User updated')));
            Navigator.pop(context);
          }
        },
        builder: (context, s) => AlertDialog(
          title: const Text('Edit user'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (s.error != null) ...[
                  InfoBanner(s.error!, tone: Tone.danger),
                  const SizedBox(height: AppSpacing.sm),
                ],
                AppTextField(label: 'First name', controller: _first),
                const SizedBox(height: AppSpacing.sm),
                AppTextField(label: 'Last name', controller: _last),
                const SizedBox(height: AppSpacing.sm),
                AppTextField(
                  label: 'Phone number',
                  controller: _phone,
                  keyboard: TextInputType.phone,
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
                if (_smartphone)
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('General admin'),
                    value: _admin,
                    onChanged: (v) => setState(() => _admin = v ?? false),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: s.busy ? null : () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: s.busy
                  ? null
                  : () => context.read<UserFormBloc>().add(
                      UserEditSubmitted(
                        userId: widget.user.id,
                        firstName: _first.text,
                        lastName: _last.text,
                        phone: _phone.text,
                        hasSmartphone: _smartphone,
                        isGeneralAdmin: _admin,
                        isActive: widget.user.isActive,
                      ),
                    ),
              child: const Text('Save'),
            ),
          ],
        ),
      );
}

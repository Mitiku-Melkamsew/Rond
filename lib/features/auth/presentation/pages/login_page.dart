import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/injection.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/gap.dart';
import '../../../sync/presentation/widgets/online_builder.dart';
import '../blocs/login_bloc.dart';
import '../blocs/login_event.dart';
import '../blocs/login_state.dart';

class LoginPage extends StatelessWidget {
  const LoginPage({super.key});

  @override
  Widget build(BuildContext context) =>
      BlocProvider(create: (_) => sl<LoginBloc>(), child: const _LoginView());
}

class _LoginView extends StatefulWidget {
  const _LoginView();

  @override
  State<_LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<_LoginView> {
  final _phone = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSizes.maxContentWidth),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSizes.pagePadding),
            child: BlocBuilder<LoginBloc, LoginState>(
              builder: (context, state) => OnlineBuilder(
                builder: (context, online) {
                  final c = context.colors;
                  final hasErr = state.error != null;
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        AppStrings.appName,
                        style: context.text.headlineLarge?.copyWith(
                          color: c.primary,
                          fontWeight: AppWeight.bold,
                        ),
                      ),
                      Gap.xs,
                      Text(
                        AppStrings.tagline,
                        style: context.text.bodyLarge?.copyWith(color: c.muted),
                      ),
                      Gap.xl,
                      if (!online) ...[
                        Container(
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          decoration: BoxDecoration(
                            color: c.warningSoft,
                            borderRadius: BorderRadius.circular(AppRadius.lg),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'No internet',
                                style: context.text.titleMedium?.copyWith(
                                  color: c.warning,
                                ),
                              ),
                              Gap.xs,
                              Text(
                                'Connect to the internet to log in.',
                                style: context.text.bodyMedium?.copyWith(
                                  color: c.warning,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Gap.lg,
                      ],
                      AppTextField(
                        label: AppStrings.phoneNumber,
                        hint: '09...',
                        controller: _phone,
                        keyboard: TextInputType.phone,
                        labelAbove: true,
                        forceErrorBorder: hasErr,
                      ),
                      Gap.md,
                      AppTextField(
                        label: AppStrings.password,
                        controller: _password,
                        obscure: true,
                        labelAbove: true,
                        errorText: state.error,
                        forceErrorBorder: hasErr,
                      ),
                      Gap.lg,
                      FilledButton(
                        onPressed: state.submitting || !online
                            ? null
                            : () => context.read<LoginBloc>().add(
                                LoginSubmitted(
                                  phone: _phone.text,
                                  password: _password.text,
                                ),
                              ),
                        child: state.submitting
                            ? Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  SizedBox.square(
                                    dimension: AppSizes.icon,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: c.muted,
                                    ),
                                  ),
                                  Gap.sm,
                                  const Text('Logging in…'),
                                ],
                              )
                            : const Text(AppStrings.login),
                      ),
                      Gap.lg,
                      Text(
                        AppStrings.accountsCreatedByAdmin,
                        textAlign: TextAlign.center,
                        style: context.text.bodyMedium?.copyWith(
                          color: c.muted,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

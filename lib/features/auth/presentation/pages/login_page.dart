import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/injection.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/gap.dart';
import '../../../../core/widgets/info_banner.dart';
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
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: BlocBuilder<LoginBloc, LoginState>(
              builder: (context, state) => OnlineBuilder(
                builder: (context, online) => Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      AppStrings.appName,
                      style: context.text.headlineMedium?.copyWith(
                        fontSize: AppFont.display,
                        fontWeight: FontWeight.w800,
                        color: context.scheme.primary,
                      ),
                    ),
                    Text(
                      AppStrings.tagline,
                      style: context.text.bodyLarge?.copyWith(
                        color: context.colors.muted,
                      ),
                    ),
                    Gap.xl,
                    if (!online) ...[
                      const InfoBanner(AppStrings.needOnlineFirstLogin),
                      Gap.lg,
                    ],
                    if (state.error != null) ...[
                      InfoBanner(state.error!, tone: Tone.danger),
                      Gap.lg,
                    ],
                    AppCard(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          AppTextField(
                            label: AppStrings.phoneNumber,
                            hint: 'Digits only, e.g. 0912345678',
                            controller: _phone,
                            keyboard: TextInputType.phone,
                          ),
                          Gap.md,
                          AppTextField(
                            label: AppStrings.password,
                            controller: _password,
                            obscure: true,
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
                                ? const SizedBox.square(
                                    dimension: AppSizes.icon,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Text(AppStrings.login),
                          ),
                        ],
                      ),
                    ),
                    Gap.lg,
                    Text(
                      AppStrings.accountsCreatedByAdmin,
                      textAlign: TextAlign.center,
                      style: context.text.bodyMedium?.copyWith(
                        color: context.colors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

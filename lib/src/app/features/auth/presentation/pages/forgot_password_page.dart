import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../domain/dtos/forgot_password_params.dart';
import '../../domain/validators/forgot_password_params_validators.dart';
import '../bloc/auth_bloc.dart';
import '../widgets/auth_widgets.dart';

class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final _form = GlobalKey<FormState>();
  final _params = ForgotPasswordParams.empty();
  final _validator = ForgotPasswordParamsValidators();

  void _submit() {
    if (!_form.currentState!.validate()) return;
    context.read<AuthBloc>().add(AuthForgotPasswordRequested(_params));
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthBloc, AuthState>(
      listener: (context, state) {
        if (state is AuthFailure) {
          showNotice(context, state.message);
        }
      },
      builder: (context, state) {
        final sent = state is AuthResetSent;
        final busy = state is AuthLoading;
        return AuthScaffold(
          back: true,
          children: [
            Text(
              sent ? 'Confira seu e-mail' : 'Esqueci a senha',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const Gap(16),
            if (busy) const SlowNotice(),
            Text(
              sent
                  ? 'Se existir uma conta com esse e-mail, enviamos um link para você redefinir a senha. Confira sua caixa de entrada.'
                  : 'Digite o e-mail da sua conta para receber um link de redefinição de senha.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSoft),
            ),
            const Gap(16),
            if (sent) ...[
              const Text(
                'O link abre o site do EuZerei. Depois de trocar a senha, volte ao app e entre.\n\nNão encontrou? Veja também o spam e procure por euzerei.suporte@gmail.com.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textMuted),
              ),
              const Gap(24),
              SubmitButton(
                label: 'Voltar para Entrar',
                onPressed: () => context.pop(),
              ),
            ] else
              Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    LabeledField(
                        label: 'E-mail',
                        child: TextFormField(
                          key: const ValueKey('email'),
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.done,
                          autofillHints: const [AutofillHints.email],
                          autocorrect: false,
                          validator: _validator.byField(_params, 'email'),
                          onChanged: _params.setEmail,
                          onFieldSubmitted: (_) => _submit(),
                          decoration: const InputDecoration(
                            hintText: 'seu@email.com',
                            prefixIcon: Icon(Icons.mail_outline),
                          ),
                        )),
                    const Gap(24),
                    SubmitButton(
                      label: 'Enviar link',
                      busy: busy,
                      onPressed: _submit,
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

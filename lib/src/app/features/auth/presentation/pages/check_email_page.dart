import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/theme/app_colors.dart';
import '../widgets/auth_widgets.dart';

class CheckEmailPage extends StatelessWidget {
  const CheckEmailPage({super.key, required this.email});

  final String email;

  @override
  Widget build(BuildContext context) {
    const note = TextStyle(color: AppColors.textMuted);
    return AuthScaffold(
      children: [
        Text(
          'Confira seu e-mail',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const Gap(16),
        Text(
          'Enviamos um e-mail para $email. Abra para continuar. '
          'O link de cadastro vale por 24 horas.',
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.textSoft),
        ),
        const Gap(12),
        const Text(
          'O link abre o site do EuZerei. Depois de confirmar, volte ao app e entre.',
          textAlign: TextAlign.center,
          style: note,
        ),
        const Gap(12),
        const Text(
          'Não chegou? Veja a pasta de spam. Se você já tem conta, o e-mail avisa isso e mostra como entrar.',
          textAlign: TextAlign.center,
          style: note,
        ),
        const Gap(24),
        SubmitButton(
          label: 'Voltar para Entrar',
          onPressed: () => context.pop(true),
        ),
        const Gap(8),
        TextButton(
          onPressed: () => context.pop(),
          child: const Text('Usar outro e-mail'),
        ),
      ],
    );
  }
}

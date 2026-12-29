import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:gap/gap.dart';

import '../bloc/session_cubit.dart';
import '../widgets/auth_widgets.dart';

/// Lugar da home até a Fase 2.
class PlaceholderHomePage extends StatelessWidget {
  const PlaceholderHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<SessionCubit>().state;
    final session = context.read<SessionCubit>();
    final signedIn = state is SessionSignedIn;
    return AuthScaffold(
      children: [
        Text(
          signedIn
              ? 'Você entrou como ${state.user.userName ?? state.user.email}.'
              : 'Você está navegando sem conta.',
          textAlign: TextAlign.center,
        ),
        const Gap(8),
        const Text(
          'A home e o catálogo chegam na próxima fase.',
          textAlign: TextAlign.center,
        ),
        const Gap(24),
        SubmitButton(
          label: signedIn ? 'Sair' : 'Entrar',
          onPressed: signedIn ? session.logout : session.showSignIn,
        ),
      ],
    );
  }
}

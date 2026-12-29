import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:gap/gap.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/utils/show_snack_bar.dart';
import '../../domain/entities/auth_provider.dart';

/// Coluna rolável: cabe em aparelho pequeno e com o teclado aberto.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({super.key, required this.children, this.back = false});

  final List<Widget> children;
  final bool back;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: back ? AppBar() : null,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: SvgPicture.asset(
                      'assets/images/logo.svg',
                      width: 150,
                      semanticsLabel: 'EuZerei',
                    ),
                  ),
                  const Gap(24),
                  ...children,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class SubmitButton extends StatelessWidget {
  const SubmitButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.busy = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: busy ? null : onPressed,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (busy) ...[
            const SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                semanticsLabel: 'Carregando',
              ),
            ),
            const Gap(8),
          ],
          Flexible(
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16),
            ),
          ),
        ],
      ),
    );
  }
}

class ProviderButtons extends StatelessWidget {
  const ProviderButtons({
    super.key,
    required this.onPressed,
    this.busy,
    this.locked = false,
  });

  /// `null` deixa os botões desabilitados.
  final ValueChanged<AuthProvider>? onPressed;
  final AuthProvider? busy;
  final bool locked;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final provider in AuthProvider.values) ...[
          OutlinedButton(
            key: ValueKey(provider),
            onPressed:
                locked || onPressed == null ? null : () => onPressed!(provider),
            style: OutlinedButton.styleFrom(
              backgroundColor: AppColors.card,
              foregroundColor: Colors.white,
              disabledForegroundColor: Colors.white54,
              side: const BorderSide(color: AppColors.border),
              minimumSize: const Size(48, 48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.control),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (busy == provider)
                  const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      semanticsLabel: 'Carregando',
                    ),
                  )
                else
                  Opacity(
                    opacity: onPressed == null ? .5 : 1,
                    child: Image.asset(
                      'assets/images/${provider.name}.png',
                      width: 20,
                      height: 20,
                    ),
                  ),
                const Gap(8),
                Flexible(
                  child: Text(
                    'Continuar com ${provider.label}',
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
          if (provider != AuthProvider.values.last) const Gap(8),
        ],
      ],
    );
  }
}

class OrDivider extends StatelessWidget {
  const OrDivider({super.key});

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        Expanded(child: Divider(color: AppColors.border)),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 12),
          child: Text('OU', style: TextStyle(color: AppColors.textMuted)),
        ),
        Expanded(child: Divider(color: AppColors.border)),
      ],
    );
  }
}

class NoticeBanner extends StatelessWidget {
  const NoticeBanner(this.message,
      {super.key, this.isError = false, this.action});

  final String message;
  final bool isError;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isError ? AppColors.errorSurface : AppColors.backgroundLight,
          border: Border.all(
            color: isError ? AppColors.errorBorder : AppColors.border,
          ),
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              message,
              style: TextStyle(
                color: isError ? AppColors.errorText : Colors.white,
              ),
            ),
            if (action != null) action!,
          ],
        ),
      ),
    );
  }
}

/// Aparece quando a espera passa de [delay]: a API pode estar acordando.
class SlowNotice extends StatefulWidget {
  const SlowNotice({
    super.key,
    this.delay = const Duration(seconds: 5),
    this.child,
  });

  /// Substitui o aviso padrão.
  final Widget? child;

  static const message =
      'O servidor está acordando. Isso pode levar até um minuto.';

  final Duration delay;

  @override
  State<SlowNotice> createState() => _SlowNoticeState();
}

class _SlowNoticeState extends State<SlowNotice> {
  late final Timer _timer;
  bool _slow = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.delay, () => setState(() => _slow = true));
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _slow
      ? widget.child ?? const NoticeBanner(SlowNotice.message)
      : const SizedBox.shrink();
}

/// Rótulo acima do campo, lido junto com ele pelo leitor de tela.
class LabeledField extends StatelessWidget {
  const LabeledField({super.key, required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(
          child: Text(
            label,
            style: const TextStyle(color: AppColors.textMuted),
          ),
        ),
        const Gap(6),
        // O rótulo entra no nó do campo; o botão do olho continua separado.
        Semantics(label: label, child: child),
      ],
    );
  }
}

/// Borda vermelha sem texto sob o campo: a mensagem fica num lugar só.
InputBorder? wrongBorder(bool wrong) => wrong
    ? OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.control),
        borderSide: const BorderSide(color: AppColors.error),
      )
    : null;

/// Aviso passageiro para falhas que não ficam na tela.
void showNotice(BuildContext context, String message) => showMessageSnackBar(
      context,
      message,
      color: AppColors.backgroundLighter,
      icon: Icons.info_outline,
      iconColor: AppColors.textSoft,
    );

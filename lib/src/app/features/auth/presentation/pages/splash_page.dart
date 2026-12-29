import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:gap/gap.dart';

import '../../../../../core/theme/app_colors.dart';
import '../bloc/session_cubit.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/splash_art.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key, required this.onAnimationEnd});

  final VoidCallback onAnimationEnd;

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  late final _controller =
      AnimationController(vsync: this, duration: SplashArt.duration);
  static const _nativeFade = Duration(milliseconds: 250);
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
      WidgetsBinding.instance
          .addPostFrameCallback((_) => widget.onAnimationEnd());
    } else {
      _play();
    }
  }

  /// Até o primeiro quadro chegar à tela, a abertura nativa cobre o app e a
  /// animação passaria escondida.
  Future<void> _play() async {
    await WidgetsBinding.instance.waitUntilFirstFrameRasterized;
    await Future<void>.delayed(_nativeFade);
    if (!mounted) return;
    await _controller.forward();
    widget.onAnimationEnd();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<SessionCubit>().state;
    return Scaffold(
      body: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final glow = SplashArt.glow(_controller.value);
          return DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0, -.16),
                radius: .9,
                colors: [
                  AppColors.primary.withValues(alpha: .38 * glow),
                  AppColors.primary.withValues(alpha: 0),
                ],
              ),
            ),
            child: child,
          );
        },
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SplashArt(animation: _controller),
                const Gap(32),
                if (state is SessionChecking)
                  const SlowNotice(child: _Waking()),
                if (state is SessionOffline) ...[
                  const Icon(Icons.wifi_off, color: AppColors.textMuted),
                  const Gap(12),
                  Semantics(
                    liveRegion: true,
                    child: Text(state.message, textAlign: TextAlign.center),
                  ),
                  const Gap(16),
                  SubmitButton(
                    label: 'Tentar de novo',
                    onPressed: context.read<SessionCubit>().restore,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Waking extends StatelessWidget {
  const _Waking();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: const Column(
        children: [
          CircularProgressIndicator(semanticsLabel: 'Carregando'),
          Gap(16),
          Text(
            'O servidor está acordando.\nIsso pode levar até um minuto.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSoft),
          ),
        ],
      ),
    );
  }
}

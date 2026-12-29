import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'src/app/features/auth/presentation/bloc/auth_bloc.dart';
import 'src/app/features/auth/presentation/bloc/session_cubit.dart';
import 'src/app/features/auth/presentation/pages/auth_page.dart';
import 'src/app/features/auth/presentation/pages/check_email_page.dart';
import 'src/app/features/auth/presentation/pages/forgot_password_page.dart';
import 'src/app/features/auth/presentation/pages/placeholder_home_page.dart';
import 'src/app/features/auth/presentation/pages/splash_page.dart';
import 'src/core/DI/dependency_injector.dart';

const _signedOutPaths = {'/entrar', '/esqueci', '/confira'};

/// Para onde ir, ou `null` para ficar.
String? sessionRedirect(
  SessionState state,
  String path, {
  required bool splashDone,
}) {
  if (!splashDone || state is SessionChecking || state is SessionOffline) {
    return path == '/' ? null : '/';
  }
  if (state is SessionSignedOut) {
    return _signedOutPaths.contains(path) ? null : '/entrar';
  }
  return path == '/inicio' ? null : '/inicio';
}

GoRouter createRouter(SessionCubit session) {
  final splashDone = ValueNotifier(false);
  return GoRouter(
    refreshListenable:
        Listenable.merge([splashDone, _StreamListenable(session.stream)]),
    redirect: (context, state) => sessionRedirect(
      session.state,
      state.matchedLocation,
      splashDone: splashDone.value,
    ),
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) =>
            SplashPage(onAnimationEnd: () => splashDone.value = true),
      ),
      GoRoute(
        path: '/entrar',
        builder: (context, state) => BlocProvider(
          create: (_) => injector<AuthBloc>(),
          child: const AuthPage(),
        ),
      ),
      GoRoute(
        path: '/esqueci',
        builder: (context, state) => BlocProvider(
          create: (_) => injector<AuthBloc>(),
          child: const ForgotPasswordPage(),
        ),
      ),
      GoRoute(
        path: '/confira',
        builder: (context, state) =>
            CheckEmailPage(email: state.extra as String? ?? ''),
      ),
      GoRoute(
        path: '/inicio',
        builder: (context, state) => const PlaceholderHomePage(),
      ),
    ],
  );
}

class _StreamListenable extends ChangeNotifier {
  _StreamListenable(Stream<Object?> stream) {
    _subscription = stream.listen((_) => notifyListeners());
  }

  late final StreamSubscription<Object?> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}

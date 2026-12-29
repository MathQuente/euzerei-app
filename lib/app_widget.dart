import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'routes.dart';
import 'src/app/features/auth/presentation/bloc/session_cubit.dart';
import 'src/core/DI/dependency_injector.dart';
import 'src/core/session/session_manager.dart';
import 'src/core/theme/app_theme.dart';

class AppWidget extends StatefulWidget {
  const AppWidget({super.key});

  @override
  State<AppWidget> createState() => _AppWidgetState();
}

class _AppWidgetState extends State<AppWidget> {
  late final AppLifecycleListener _lifecycle;
  late final _session = injector<SessionCubit>();
  late final _router = createRouter(_session);

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _onResume);
    _refreshSession();
    _session.restore();
  }

  void _refreshSession() => injector<SessionManager>().refreshIfStale();

  /// Rotas de login opcional não devolvem 401, então a sessão é conferida
  /// também ao voltar para o app.
  void _onResume() {
    _refreshSession();
    _session.check();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _session,
      child: MaterialApp.router(
        title: 'EuZerei',
        theme: buildAppTheme(),
        routerConfig: _router,
      ),
    );
  }
}

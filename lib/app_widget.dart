import 'package:flutter/material.dart';

import 'routes.dart';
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

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _refreshSession);
    _refreshSession();
  }

  void _refreshSession() => injector<SessionManager>().refreshIfStale();

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'EuZerei',
      theme: buildAppTheme(),
      routerConfig: router,
    );
  }
}

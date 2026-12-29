import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:logger/logger.dart';
import 'package:marionette_flutter/marionette_flutter.dart';
import 'package:marionette_logger/marionette_logger.dart';

import 'app_widget.dart';
import 'src/core/DI/dependency_injector.dart';

Future<void> main() async {
  final logCollector = LoggerLogCollector();

  if (kDebugMode) {
    MarionetteBinding.ensureInitialized(
      MarionetteConfiguration(logCollector: logCollector),
    );
  } else {
    WidgetsFlutterBinding.ensureInitialized();
  }

  Intl.defaultLocale = 'pt_BR';
  await initializeDateFormatting('pt_BR');

  setupDependencyInjector(
    logger: Logger(output: MultiOutput([ConsoleOutput(), logCollector])),
  );
  runApp(const AppWidget());
}

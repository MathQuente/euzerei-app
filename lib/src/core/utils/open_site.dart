import 'package:url_launcher/url_launcher.dart';

import 'env.dart';

/// Abre uma página do site no navegador.
Future<bool> openSite(String path) => launchUrl(
      Uri.parse('${Env.apiUrl.replaceFirst(RegExp(r'/api$'), '')}$path'),
      mode: LaunchMode.externalApplication,
    );

import 'package:flutter/services.dart';
import 'package:flutter_web_auth_2/flutter_web_auth_2.dart';

typedef BrowserAuthenticator = Future<String> Function({
  required String url,
  required String callbackUrlScheme,
});

/// Abre o login do provedor numa aba do navegador e espera a volta ao app.
class OAuthBrowserDatasource {
  OAuthBrowserDatasource({BrowserAuthenticator? authenticate})
      : _authenticate = authenticate ??
            (({required url, required callbackUrlScheme}) =>
                FlutterWebAuth2.authenticate(
                  url: url,
                  callbackUrlScheme: callbackUrlScheme,
                ));

  static const callbackScheme = 'com.euzerei.app';

  final BrowserAuthenticator _authenticate;

  /// `null` quando a pessoa fecha a aba sem concluir.
  Future<Uri?> open(Uri url) async {
    try {
      return Uri.parse(
        await _authenticate(
          url: url.toString(),
          callbackUrlScheme: callbackScheme,
        ),
      );
    } on PlatformException catch (error) {
      if (error.code == 'CANCELED') return null;
      rethrow;
    }
  }
}

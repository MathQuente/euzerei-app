import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// Seletor de contas nativo do Google.
class GoogleSignInDatasource {
  GoogleSignInDatasource({
    required String serverClientId,
    GoogleSignIn? googleSignIn,
  })  : _serverClientId = serverClientId,
        _google = googleSignIn ?? GoogleSignIn.instance;

  final String _serverClientId;
  final GoogleSignIn _google;
  Future<void>? _ready;

  /// Só o sucesso fica guardado: uma falha passageira pode ser repetida.
  Future<void> _initialize() => _ready ??= _google
          .initialize(serverClientId: _serverClientId)
          .onError((Object error, StackTrace stack) {
        _ready = null;
        Error.throwWithStackTrace(error, stack);
      });

  /// Token de identidade da conta escolhida; `null` se a pessoa desistir.
  Future<String?> idToken() async {
    try {
      await _initialize();
      final account = await _google.authenticate();
      final token = account.authentication.idToken;
      if (token == null) throw StateError('Google sem token de identidade');
      return token;
    } on GoogleSignInException catch (error) {
      // Pacote ou SHA-1 errados no Google Cloud também chegam por aqui.
      if (kDebugMode) debugPrint('Google: ${error.code} ${error.description}');
      // O Android também usa `canceled` para recusas, com o código na frente
      // da descrição (`[16] Account reauth failed.`).
      final refused = error.description?.startsWith('[') ?? false;
      if (error.code == GoogleSignInExceptionCode.canceled && !refused) {
        return null;
      }
      rethrow;
    }
  }

  /// Sem isso, o próximo login não deixa escolher outra conta.
  Future<void> signOut() async {
    await _initialize();
    await _google.signOut();
  }
}

import 'package:dio/dio.dart';

class DioFactory {
  /// Prazo longo porque a API pode demorar a acordar.
  static const timeout = Duration(seconds: 60);

  /// A rede do Dart não segue a política de texto puro do Android, e o cookie
  /// jar envia cookie `Secure` também por HTTP: a trava é aqui.
  static Dio create(String baseUrl, {required bool allowHttp}) {
    if (!allowHttp && Uri.parse(baseUrl).scheme != 'https') {
      throw ArgumentError.value(baseUrl, 'baseUrl', 'precisa ser https');
    }
    return Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: timeout,
        sendTimeout: timeout,
        receiveTimeout: timeout,
      ),
    );
  }
}

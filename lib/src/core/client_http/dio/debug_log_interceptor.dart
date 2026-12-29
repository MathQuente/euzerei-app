import 'package:dio/dio.dart';
import 'package:logger/logger.dart';

/// Só método, caminho e status: corpo, query e cabeçalhos levam senha, código
/// de login e cookie.
class DebugLogInterceptor extends Interceptor {
  DebugLogInterceptor(this._logger);

  final Logger _logger;

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    _log(response.requestOptions, response.statusCode);
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    _log(err.requestOptions, err.response?.statusCode ?? err.type.name);
    handler.next(err);
  }

  void _log(RequestOptions options, Object? status) =>
      _logger.i('${options.method} ${options.path} -> $status');
}

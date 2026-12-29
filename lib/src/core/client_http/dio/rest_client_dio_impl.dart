import 'package:dio/dio.dart';

import '../client_http.dart';

class RestClientDioImpl implements IRestClient {
  RestClientDioImpl({required Dio dio}) : _dio = dio;

  final Dio _dio;

  @override
  Future<RestClientResponse> get(RestClientRequest request) =>
      _send('GET', request);

  @override
  Future<RestClientResponse> post(RestClientRequest request) =>
      _send('POST', request);

  @override
  Future<RestClientResponse> put(RestClientRequest request) =>
      _send('PUT', request);

  @override
  Future<RestClientResponse> patch(RestClientRequest request) =>
      _send('PATCH', request);

  @override
  Future<RestClientResponse> delete(RestClientRequest request) =>
      _send('DELETE', request);

  Future<RestClientResponse> _send(
    String method,
    RestClientRequest request,
  ) async {
    try {
      final response = await _dio.request<dynamic>(
        request.path,
        data: request.data,
        queryParameters: request.queryParameters,
        options: Options(method: method, headers: request.headers),
      );
      return RestClientResponse(
        data: response.data,
        statusCode: response.statusCode,
      );
    } on DioException catch (error) {
      throw toRestClientException(error);
    }
  }
}

RestClientException toRestClientException(DioException error) {
  final response = error.response;
  return RestClientException(
    message: _message(error),
    statusCode: response?.statusCode,
    data: response?.data,
    stackTracing: error.stackTrace,
  );
}

String _message(DioException error) {
  switch (error.type) {
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
      return 'O servidor demorou para responder. Tente de novo.';
    case DioExceptionType.connectionError:
      return 'Sem conexão. Verifique sua internet.';
    default:
      break;
  }

  final status = error.response?.statusCode ?? 0;
  if (status == 429) {
    return 'Muitas tentativas. Aguarde um pouco e tente de novo.';
  }

  const generic = 'Algo deu errado. Tente de novo.';
  final data = error.response?.data;
  if (status >= 500 || data is! Map) return generic;

  final fields = data['error'];
  if (fields is Map && fields.isNotEmpty) {
    final first = fields.values.first;
    if (first is List && first.isNotEmpty) return '${first.first}';
  }
  final text = data['message'] ?? data['detail'] ?? data['title'];
  return text is String && text.isNotEmpty ? text : generic;
}

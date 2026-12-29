import 'dart:io';

import 'package:dio/dio.dart';

import 'session_manager.dart';

/// Precisa vir antes do `CookieManager`: espera o refresh antes de os cookies
/// serem lidos e descarta `Set-Cookie` de respostas antigas antes de salvos.
class SessionInterceptor extends Interceptor {
  SessionInterceptor({required SessionManager session, required Dio dio})
      : _session = session,
        _dio = dio;

  static const _generationKey = 'sessionGeneration';
  static const _retriedKey = 'sessionRetried';
  static const _publicPaths = {
    '/auth/login',
    '/auth/register',
    '/auth/register/confirm',
    '/auth/forgot-password',
    '/auth/reset-password',
    '/auth/reset-password/validate',
    '/auth/verify-email',
    '/auth/email-change/confirm',
    '/auth/refresh',
    '/auth/logout',
    '/auth/app/exchange',
    '/auth/app/google',
  };

  final SessionManager _session;
  final Dio _dio;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (options.extra[skipSessionKey] != true) await _session.ready;
    options.extra[_generationKey] = _session.generation;
    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    _dropStaleCookies(response);
    handler.next(response);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final options = err.requestOptions;
    final response = err.response;
    if (response == null) return handler.next(err);

    final stale = _dropStaleCookies(response);
    final sentAt = options.extra[_generationKey] as int;
    if (response.statusCode != 401 ||
        _session.belongsToEndedSession(sentAt) ||
        options.extra[skipSessionKey] == true ||
        _publicPaths.contains(Uri.parse(options.path).path)) {
      return handler.next(err);
    }

    if (options.extra[_retriedKey] == true) {
      await _session.expire();
      return handler.next(err);
    }

    try {
      if (!stale && !await _session.refresh()) return handler.next(err);
      options.extra[_retriedKey] = true;
      handler.resolve(await _dio.fetch<dynamic>(options));
    } on DioException catch (retryError) {
      handler.next(retryError);
    }
  }

  bool _dropStaleCookies(Response response) {
    final sentAt = response.requestOptions.extra[_generationKey];
    final stale = sentAt != null && sentAt != _session.generation;
    // A resposta do próprio refresh chega antes de a geração mudar.
    if (stale) response.headers.removeAll(HttpHeaders.setCookieHeader);
    return stale;
  }
}

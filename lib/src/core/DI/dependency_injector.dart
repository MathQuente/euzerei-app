import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio/dio.dart';
import 'package:dio_cookie_manager/dio_cookie_manager.dart';
import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';
import 'package:logger/logger.dart';

import '../client_http/client_http.dart';
import '../client_http/dio/debug_log_interceptor.dart';
import '../client_http/dio/dio_factory.dart';
import '../client_http/dio/rest_client_dio_impl.dart';
import '../session/secure_cookie_storage.dart';
import '../session/session_interceptor.dart';
import '../session/session_manager.dart';
import '../utils/env.dart';

final injector = GetIt.instance;

/// Dio, cookie jar e sessão são únicos: a trava de refresh só vale assim.
void setupDependencyInjector({Logger? logger}) {
  injector.registerLazySingleton<Logger>(() => logger ?? Logger());

  final dio = DioFactory.create(Env.apiUrl, allowHttp: kDebugMode);
  const storage = SecureCookieStorage();
  final cookieJar = PersistCookieJar(storage: storage);
  final session = SessionManager(
    dio: dio,
    cookieJar: cookieJar,
    storage: storage,
  );
  dio.interceptors.addAll([
    SessionInterceptor(session: session, dio: dio),
    CookieManager(cookieJar),
    if (kDebugMode) DebugLogInterceptor(injector<Logger>()),
  ]);

  injector
    ..registerSingleton<Dio>(dio)
    ..registerSingleton<SessionManager>(session)
    ..registerSingleton<IRestClient>(RestClientDioImpl(dio: dio));
}

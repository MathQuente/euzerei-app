import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio/dio.dart';
import 'package:dio_cookie_manager/dio_cookie_manager.dart';
import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';
import 'package:logger/logger.dart';

import '../../app/features/auth/data/datasources/auth_remote_datasource.dart';
import '../../app/features/auth/data/datasources/google_sign_in_datasource.dart';
import '../../app/features/auth/data/datasources/oauth_browser_datasource.dart';
import '../../app/features/auth/data/repositories/auth_repository_impl.dart';
import '../../app/features/auth/domain/repositories/auth_repository_interface.dart';
import '../../app/features/auth/domain/usecases/forgot_password_usecase.dart';
import '../../app/features/auth/domain/usecases/login_usecase.dart';
import '../../app/features/auth/domain/usecases/logout_usecase.dart';
import '../../app/features/auth/domain/usecases/provider_login_usecase.dart';
import '../../app/features/auth/domain/usecases/register_usecase.dart';
import '../../app/features/auth/domain/usecases/restore_session_usecase.dart';
import '../../app/features/auth/presentation/bloc/auth_bloc.dart';
import '../../app/features/auth/presentation/bloc/session_cubit.dart';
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

  _setupAuth();
}

void _setupAuth() {
  injector
    ..registerLazySingleton<IAuthRepository>(
      () => AuthRepositoryImpl(
        datasource: AuthRemoteDatasource(client: injector()),
        browser: OAuthBrowserDatasource(),
        google: GoogleSignInDatasource(
          serverClientId: Env.googleServerClientId,
        ),
        session: injector(),
        apiUrl: Env.apiUrl,
      ),
    )
    ..registerFactory(() => LoginUsecase(repository: injector()))
    ..registerFactory(() => RegisterUsecase(repository: injector()))
    ..registerFactory(() => ForgotPasswordUsecase(repository: injector()))
    ..registerFactory(() => ProviderLoginUsecase(repository: injector()))
    ..registerFactory(() => RestoreSessionUsecase(repository: injector()))
    ..registerFactory(() => LogoutUsecase(repository: injector()))
    ..registerFactory(
      () => AuthBloc(
        login: injector(),
        register: injector(),
        forgotPassword: injector(),
        providerLogin: injector(),
      ),
    )
    ..registerLazySingleton(
      () => SessionCubit(
        restoreSession: injector(),
        logout: injector(),
        expired: injector<SessionManager>().expired,
      ),
    );
}

import 'dart:async';
import 'dart:convert';

import 'package:cookie_jar/cookie_jar.dart';
import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:euzerei/src/app/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:euzerei/src/app/features/auth/data/datasources/google_sign_in_datasource.dart';
import 'package:euzerei/src/app/features/auth/data/datasources/oauth_browser_datasource.dart';
import 'package:euzerei/src/app/features/auth/data/datasources/pkce.dart';
import 'package:euzerei/src/app/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:euzerei/src/app/features/auth/domain/dtos/login_params.dart';
import 'package:euzerei/src/app/features/auth/domain/entities/auth_provider.dart';
import 'package:euzerei/src/app/features/auth/domain/errors/auth_exceptions.dart';
import 'package:euzerei/src/core/client_http/dio/rest_client_dio_impl.dart';
import 'package:euzerei/src/core/errors/errors.dart';
import 'package:euzerei/src/core/session/session_interceptor.dart';
import 'package:euzerei/src/core/session/session_manager.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeApi implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  final statuses = <String, int>{};
  final bodies = <String, Map<String, dynamic>>{};
  bool offline = false;
  String? hang;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    if (options.path == hang) await Completer<void>().future;
    if (offline) {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'offline',
      );
    }
    final body = options.path == '/users/me'
        ? {
            'user': {'id': '1', 'email': 'ana@exemplo.com', 'userName': 'ana'}
          }
        : bodies[options.path] ?? <String, dynamic>{};
    return ResponseBody.fromString(
      jsonEncode(body),
      statuses[options.path] ?? 200,
      headers: {
        // O lib responde os erros como problem+json.
        'content-type': [
          (statuses[options.path] ?? 200) < 400
              ? 'application/json'
              : 'application/problem+json',
        ],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  const verifier = 'dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk';
  late FakeApi api;
  late String? callback;
  late Uri opened;
  late CookieJar cookies;
  late SessionManager session;
  late AuthRepositoryImpl repository;
  late FakeGoogle google;

  setUp(() {
    api = FakeApi();
    callback = 'com.euzerei.app://auth?code=abc';
    cookies = CookieJar();
    final dio = Dio(BaseOptions(baseUrl: 'https://api.teste/api'))
      ..httpClientAdapter = api;
    session = SessionManager(
      dio: dio,
      cookieJar: cookies,
      storage: MemoryStorage(),
    );
    dio.interceptors.add(SessionInterceptor(session: session, dio: dio));
    google = FakeGoogle();
    repository = AuthRepositoryImpl(
      google: google,
      logoutTimeout: const Duration(milliseconds: 50),
      datasource: AuthRemoteDatasource(client: RestClientDioImpl(dio: dio)),
      browser: OAuthBrowserDatasource(
        authenticate: ({required url, required callbackUrlScheme}) async {
          opened = Uri.parse(url);
          expect(callbackUrlScheme, 'com.euzerei.app');
          final back = callback;
          if (back == null) throw PlatformException(code: 'CANCELED');
          return back;
        },
      ),
      session: session,
      apiUrl: 'https://api.teste/api',
      pkce: () => Pkce.fromVerifier(verifier),
    );
  });

  String message(Object error) => (error as BaseException).message;

  test('o desafio PKCE é o SHA-256 do verificador', () {
    // Vetor da RFC 7636, apêndice B.
    expect(
      Pkce.fromVerifier(verifier).challenge,
      'E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM',
    );
    final generated = Pkce.generate();
    expect(generated.verifier, matches(r'^[A-Za-z0-9_-]{43}$'));
    expect(generated.verifier, isNot(Pkce.generate().verifier));
    expect(
      generated.challenge,
      base64Url
          .encode(sha256.convert(ascii.encode(generated.verifier)).bytes)
          .replaceAll('=', ''),
    );
  });

  test('login pede a sessão de app e devolve a pessoa', () async {
    final result = await repository
        .login(LoginParams(email: 'ana@exemplo.com', password: 'segredo'));

    expect(result.getOrNull()?.userName, 'ana');
    expect(api.requests.first.path, '/auth/login');
    expect(api.requests.first.headers['x-client'], 'app');
    expect(api.requests.first.data,
        {'email': 'ana@exemplo.com', 'password': 'segredo'});
  });

  test('400 no login vira credencial errada; 500 não', () async {
    // O lib responde 400, não 401, para e-mail ou senha errados.
    api.statuses['/auth/login'] = 400;
    var error = (await repository.login(LoginParams())).exceptionOrNull()!;
    expect(error, isA<WrongCredentialsException>());
    expect(message(error), AuthRepositoryImpl.wrongCredentials);
    expect(api.requests, hasLength(1));

    api.statuses['/auth/login'] = 500;
    error = (await repository.login(LoginParams())).exceptionOrNull()!;
    expect(error, isNot(isA<WrongCredentialsException>()));
  });

  test('provedor: abre com o desafio e troca o código', () async {
    final result = await repository.loginWithProvider(
      AuthProvider.discord,
      acceptedTerms: true,
    );

    expect(result.isSuccess(), isTrue);
    expect(opened.path, '/api/auth/discord');
    expect(opened.queryParameters, {
      'client': 'app',
      'code_challenge': Pkce.fromVerifier(verifier).challenge,
      'acceptedTerms': 'true',
    });
    expect(api.requests.first.path, '/auth/app/exchange');
    expect(api.requests.first.data, {'code': 'abc', 'codeVerifier': verifier});
    expect(api.requests.first.headers['x-client'], 'app');
  });

  test('sem aceite, o parâmetro dos termos não vai', () async {
    await repository.loginWithProvider(
      AuthProvider.discord,
      acceptedTerms: false,
    );

    expect(opened.path, '/api/auth/discord');
    expect(opened.queryParameters, isNot(contains('acceptedTerms')));
  });

  test('provedor: cancelar, erro e volta sem código não trocam nada', () async {
    Future<Object> failWith(String? back) async {
      callback = back;
      return (await repository.loginWithProvider(
        AuthProvider.discord,
        acceptedTerms: false,
      ))
          .exceptionOrNull()!;
    }

    expect(message(await failWith(null)), 'Login cancelado.');
    expect(
      await failWith('com.euzerei.app://auth?error=account_suspended'),
      isA<SuspendedException>(),
    );
    expect(
      message(await failWith('com.euzerei.app://auth?error=qualquer')),
      AuthRepositoryImpl.providerFailed,
    );
    expect(
      await failWith('com.euzerei.app://auth?error=terms_required'),
      isA<TermsRequiredException>(),
    );
    expect(
      message(await failWith('com.euzerei.app://auth')),
      AuthRepositoryImpl.providerFailed,
    );
    expect(
      message(await failWith('com.euzerei.app://auth?code=x&error=negado')),
      AuthRepositoryImpl.providerFailed,
    );
    expect(api.requests, isEmpty);
  });

  test('primeira abertura e logout não avisam sessão encerrada', () async {
    var expired = 0;
    session.expired.listen((_) => expired++);
    api.statuses['/users/me'] = 401;

    final result = await repository.currentUser();
    await repository.logout();
    await Future<void>.delayed(Duration.zero);

    expect((result.exceptionOrNull()! as BaseException).statusCode, 401);
    expect(expired, 0);
  });

  Future<Object> googleFailure() async => (await repository.loginWithProvider(
        AuthProvider.google,
        acceptedTerms: false,
      ))
          .exceptionOrNull()!;

  test('Google: manda o token e o aceite, sem abrir o navegador', () async {
    final result = await repository.loginWithProvider(
      AuthProvider.google,
      acceptedTerms: true,
    );

    expect(result.getOrNull()?.userName, 'ana');
    expect(api.requests.first.path, '/auth/app/google');
    expect(api.requests.first.data,
        {'idToken': 'id-token', 'acceptedTerms': true});
    expect(api.requests.first.headers['x-client'], 'app');
  });

  test('Google: desistir ou falhar no aparelho não chama a API', () async {
    google.token = null;
    expect(message(await googleFailure()), 'Login cancelado.');

    google.failing = true;
    expect(
      message(await googleFailure()),
      AuthRepositoryImpl.providerFailed,
    );
    expect(api.requests, isEmpty);
  });

  test('Google: cada recusa da API vira o erro certo', () async {
    Future<Object> refuse(String code) async {
      api.statuses['/auth/app/google'] = 403;
      // Corpo problem+json, como o lib responde.
      api.bodies['/auth/app/google'] = {
        'type': 'about:blank',
        'title': 'Forbidden',
        'status': 403,
        'detail': 'recusado',
        'message': 'recusado',
        'code': code,
      };
      return googleFailure();
    }

    expect(await refuse('terms_required'), isA<TermsRequiredException>());
    expect(await refuse('account_suspended'), isA<SuspendedException>());

    final unverified = await refuse('email_not_verified') as BaseException;
    expect(unverified, isNot(isA<SuspendedException>()));
    expect(unverified.statusCode, isNull);
    expect(unverified.message, contains('não foi verificado'));
  });

  test('sair também solta a conta do Google, sem depender disso', () async {
    await repository.logout();
    expect(google.signOuts, 1);

    google.failing = true;
    expect((await repository.logout()).isSuccess(), isTrue);
  });

  Future<void> withCookie() => cookies.saveFromResponse(
        Uri.parse('https://api.teste/api/auth/refresh'),
        [Cookie('refreshToken', 'r1')..path = '/'],
      );

  Future<List<Cookie>> storedCookies() =>
      cookies.loadForRequest(Uri.parse('https://api.teste/api/auth/refresh'));

  test('login sem perfil não deixa cookie no aparelho', () async {
    api.statuses['/users/me'] = 500;
    final attempts = [
      () => repository.login(LoginParams()),
      () => repository.loginWithProvider(AuthProvider.google,
          acceptedTerms: false),
      () => repository.loginWithProvider(AuthProvider.discord,
          acceptedTerms: false),
    ];
    for (final attempt in attempts) {
      await withCookie();
      expect((await attempt()).isError(), isTrue);
      expect(await storedCookies(), isEmpty);
    }
  });

  test('servidor mudo não segura a saída', () async {
    await withCookie();
    api.hang = '/auth/logout';

    final result =
        await repository.logout().timeout(const Duration(seconds: 2));

    expect(result.isSuccess(), isTrue);
    expect(await storedCookies(), isEmpty);
  });

  test('sair apaga os cookies mesmo sem rede', () async {
    final uri = Uri.parse('https://api.teste/api/auth/refresh');
    await cookies
        .saveFromResponse(uri, [Cookie('refreshToken', 'r1')..path = '/']);
    api.offline = true;

    final result = await repository.logout();

    expect(result.isSuccess(), isTrue);
    expect(await cookies.loadForRequest(uri), isEmpty);
  });
}

class FakeGoogle implements GoogleSignInDatasource {
  String? token = 'id-token';
  bool failing = false;
  int signOuts = 0;

  @override
  Future<String?> idToken() async {
    if (failing) throw StateError('sem Google');
    return token;
  }

  @override
  Future<void> signOut() async {
    signOuts++;
    if (failing) throw StateError('sem Google');
  }
}

class MemoryStorage implements Storage {
  final _data = <String, String>{};

  @override
  Future<void> init(bool persistSession, bool ignoreExpires) async {}

  @override
  Future<String?> read(String key) async => _data[key];

  @override
  Future<void> write(String key, String value) async => _data[key] = value;

  @override
  Future<void> delete(String key) async => _data.remove(key);

  @override
  Future<void> deleteAll(List<String> keys) async => keys.forEach(_data.remove);
}

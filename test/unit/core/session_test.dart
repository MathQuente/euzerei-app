import 'dart:async';
import 'dart:typed_data';

import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio/dio.dart';
import 'package:dio_cookie_manager/dio_cookie_manager.dart';
import 'package:euzerei/src/core/session/session_interceptor.dart';
import 'package:euzerei/src/core/session/session_manager.dart';
import 'package:flutter_test/flutter_test.dart';

/// API de mentira: o access token vale enquanto for igual a [access].
class FakeApi implements HttpClientAdapter {
  String access = 'a1';
  String refresh = 'r1';
  int refreshCalls = 0;
  bool refreshOffline = false;
  Completer<void>? holdRefresh;
  Completer<void>? holdSlow;
  final hits = <String>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final cookie = '${options.headers['cookie'] ?? ''}';
    hits.add(options.path);
    if (options.path == '/auth/refresh') {
      refreshCalls++;
      await holdRefresh?.future;
      if (refreshOffline) {
        throw DioException.connectionError(
          requestOptions: options,
          reason: 'offline',
        );
      }
      if (!cookie.contains('refreshToken=$refresh')) return _cleared();
      refresh = 'r${refreshCalls + 1}';
      access = 'a${refreshCalls + 1}';
      return _reply(200, [
        'accessToken=$access; Path=/; Max-Age=900; HttpOnly; Secure; SameSite=Lax',
        'refreshToken=$refresh; Path=/; Max-Age=900; HttpOnly; Secure; SameSite=Lax',
      ]);
    }
    if (options.path == '/slow') {
      final valid = cookie.contains('accessToken=$access');
      final held = holdSlow?.isCompleted == false;
      await holdSlow?.future;
      if (valid && held) {
        return _reply(200, [
          'accessToken=renovado; Path=/; Max-Age=900; HttpOnly; Secure; SameSite=Lax'
        ]);
      }
      // Como o lib: refresh antigo derruba os cookies.
      if (!valid && !cookie.contains('refreshToken=$refresh')) {
        return _cleared();
      }
    }
    return cookie.contains('accessToken=$access') ? _reply(200) : _reply(401);
  }

  ResponseBody _cleared() => _reply(401, [
        'accessToken=; Path=/; Max-Age=0',
        'refreshToken=; Path=/; Max-Age=0',
      ]);

  ResponseBody _reply(int status, [List<String> cookies = const []]) =>
      ResponseBody.fromString(
        '{}',
        status,
        headers: {
          'content-type': ['application/json'],
          if (cookies.isNotEmpty) 'set-cookie': cookies,
        },
      );

  @override
  void close({bool force = false}) {}
}

class MemoryStorage implements Storage {
  final values = <String, String>{};
  Completer<void>? holdRead;

  @override
  Future<void> init(bool persistSession, bool ignoreExpires) async {}
  @override
  Future<String?> read(String key) async {
    if (key == 'lastRefresh') await holdRead?.future;
    return values[key];
  }

  @override
  Future<void> write(String key, String value) async => values[key] = value;
  @override
  Future<void> delete(String key) async => values.remove(key);
  @override
  Future<void> deleteAll(List<String> keys) async =>
      keys.forEach(values.remove);
}

void main() {
  const base = 'https://api.test/api';
  late FakeApi api;
  late Dio dio;
  late PersistCookieJar jar;
  late SessionManager session;
  late DateTime now;
  late MemoryStorage storage;
  late int expirations;

  setUp(() {
    api = FakeApi();
    now = DateTime(2026);
    expirations = 0;
    dio = Dio(BaseOptions(baseUrl: base))..httpClientAdapter = api;
    storage = MemoryStorage();
    jar = PersistCookieJar(storage: storage);
    session = SessionManager(
      dio: dio,
      cookieJar: jar,
      storage: storage,
      now: () => now,
    );
    session.expired.listen((_) => expirations++);
    dio.interceptors.addAll([
      SessionInterceptor(session: session, dio: dio),
      CookieManager(jar),
    ]);
  });

  Future<void> signIn({String access = 'a1', String refresh = 'r1'}) =>
      jar.saveFromResponse(Uri.parse('$base/auth/login'), [
        Cookie('accessToken', access)..path = '/',
        Cookie('refreshToken', refresh)..path = '/',
      ]);

  Future<Set<String>> stored() async => {
        for (final c in await jar.loadForRequest(Uri.parse('$base/me')))
          '${c.name}=${c.value}',
      };

  test('vários 401 ao mesmo tempo fazem um único refresh', () async {
    await signIn(access: 'vencido');

    final responses = await Future.wait(
      [dio.get('/me'), dio.get('/me'), dio.get('/me')],
    );

    expect(responses.map((r) => r.statusCode), everyElement(200));
    expect(api.refreshCalls, 1);
  });

  test('refresh recusado encerra a sessão', () async {
    await signIn(access: 'vencido', refresh: 'morto');

    await expectLater(dio.get('/me'), throwsA(isA<DioException>()));
    await pumpEventQueue();

    expect(expirations, 1);
    expect(await stored(), isEmpty);
  });

  test('sem rede no refresh mantém a sessão', () async {
    await signIn(access: 'vencido');
    api.refreshOffline = true;

    await expectLater(dio.get('/me'), throwsA(isA<DioException>()));
    await pumpEventQueue();

    expect(expirations, 0);
    expect(await stored(), contains('refreshToken=r1'));
  });

  test('401 em rota pública não tenta refresh', () async {
    await signIn(access: 'vencido');

    await expectLater(dio.post('/auth/login'), throwsA(isA<DioException>()));

    expect(api.refreshCalls, 0);
    expect(expirations, 0);
  });

  test('401 sem sessão não dispara expiração', () async {
    await expectLater(dio.get('/me'), throwsA(isA<DioException>()));
    await pumpEventQueue();

    expect(api.refreshCalls, 0);
    expect(expirations, 0);
  });

  test('401 depois do refresh encerra a sessão sem repetir em laço', () async {
    await signIn(access: 'vencido');
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          if (options.path == '/me') api.access = 'outro';
          handler.next(options);
        },
      ),
    );

    await expectLater(dio.get('/me'), throwsA(isA<DioException>()));
    await pumpEventQueue();

    expect(api.refreshCalls, 1);
    expect(expirations, 1);
  });

  test('resposta antiga não apaga os cookies novos', () async {
    await signIn(access: 'vencido');
    api.holdSlow = Completer<void>();

    final slow = dio.get('/slow');
    await pumpEventQueue();
    await session.refresh();
    api.holdSlow!.complete();

    expect((await slow).statusCode, 200);
    expect(await stored(), containsAll(['accessToken=a2', 'refreshToken=r2']));
    expect(expirations, 0);
  });

  test('pedidos esperam o refresh da abertura', () async {
    await signIn();
    api.holdRefresh = Completer<void>();

    final check = session.refreshIfStale();
    final request = dio.get('/me');
    await pumpEventQueue();
    expect(api.hits, ['/auth/refresh']);
    api.holdRefresh!.complete();
    await check;

    expect((await request).statusCode, 200);
    expect(api.refreshCalls, 1);
    expect(expirations, 0);
  });

  test('refresh ao abrir acontece no máximo uma vez por dia', () async {
    await signIn();

    await session.refreshIfStale();
    now = now.add(const Duration(hours: 23));
    await session.refreshIfStale();
    expect(api.refreshCalls, 1);

    now = now.add(const Duration(hours: 2));
    await session.refreshIfStale();
    expect(api.refreshCalls, 2);
  });

  test('pedidos novos esperam um refresh em andamento', () async {
    await signIn();
    api.holdRefresh = Completer<void>();

    final refresh = session.refresh();
    await pumpEventQueue();
    final request = dio.get('/me');
    await pumpEventQueue();
    expect(api.hits, ['/auth/refresh']);

    api.holdRefresh!.complete();
    await refresh;
    expect((await request).statusCode, 200);
  });

  test('encerrar a sessão apaga os cookies', () async {
    await signIn();

    await session.clear();

    expect(await stored(), isEmpty);
  });

  test('resposta que chega depois do logout não traz cookie de volta',
      () async {
    await signIn();
    api.holdSlow = Completer<void>();

    final slow = dio.get('/slow');
    await pumpEventQueue();
    await session.clear();
    api.holdSlow!.complete();
    await slow;

    expect(await stored(), isEmpty);
  });

  test('pedido de antes do logout não é repetido na conta seguinte', () async {
    await signIn(access: 'vencido');
    api.holdSlow = Completer<void>();

    final slow = dio.get('/slow');
    final failed = expectLater(slow, throwsA(isA<DioException>()));
    await pumpEventQueue();
    await session.clear();
    await signIn(refresh: 'outro');
    api.holdSlow!.complete();
    await failed;
    await pumpEventQueue();

    expect(api.hits, ['/slow']);
    expect(expirations, 0);
    expect(await stored(), contains('refreshToken=outro'));
  });

  test('refresh que termina depois do logout não vale', () async {
    await signIn();
    api.holdRefresh = Completer<void>();

    final refresh = session.refresh();
    await pumpEventQueue();
    await session.clear();
    api.holdRefresh!.complete();

    expect(await refresh, isFalse);
    expect(await stored(), isEmpty);
  });

  test('refresh recusado depois do logout não derruba o novo login', () async {
    await signIn(refresh: 'morto');
    api.holdRefresh = Completer<void>();

    final refresh = session.refresh();
    await pumpEventQueue();
    await session.clear();
    await signIn(refresh: 'novo');
    api.holdRefresh!.complete();

    expect(await refresh, isFalse);
    await pumpEventQueue();
    expect(expirations, 0);
    expect(await stored(), contains('refreshToken=novo'));
  });

  test('o limite de um refresh por dia vale depois de reabrir o app', () async {
    await signIn();
    await session.refreshIfStale();

    final reopened = SessionManager(
      dio: dio,
      cookieJar: jar,
      storage: storage,
      now: () => now,
    );
    await reopened.refreshIfStale();

    expect(api.refreshCalls, 1);
  });

  test('rota pública com query continua sem refresh', () async {
    await signIn(access: 'vencido');

    await expectLater(
      dio.get('/auth/verify-email?token=x'),
      throwsA(isA<DioException>()),
    );

    expect(api.refreshCalls, 0);
  });

  test('pedidos esperam a checagem enquanto ela lê o armazenamento', () async {
    await signIn();
    storage.holdRead = Completer<void>();

    final check = session.refreshIfStale();
    final request = dio.get('/me');
    await pumpEventQueue();
    expect(api.hits, isEmpty);

    storage.holdRead!.complete();
    await check;
    await request;
    expect(api.hits, ['/auth/refresh', '/me']);
  });

  test('login depois do logout renova na próxima abertura', () async {
    await signIn();
    await session.refreshIfStale();

    await session.clear();
    await signIn(refresh: api.refresh);
    await session.refreshIfStale();

    expect(api.refreshCalls, 2);
  });
}

import 'dart:async';

import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio/dio.dart';

const skipSessionKey = 'skipSession';

class SessionManager {
  SessionManager({
    required Dio dio,
    required CookieJar cookieJar,
    required Storage storage,
    DateTime Function() now = DateTime.now,
  })  : _dio = dio,
        _cookieJar = cookieJar,
        _storage = storage,
        _now = now;

  static const refreshPath = '/auth/refresh';
  static const refreshInterval = Duration(days: 1);

  final Dio _dio;
  static const _lastRefreshKey = 'lastRefresh';

  final CookieJar _cookieJar;
  final Storage _storage;
  final DateTime Function() _now;
  final _expired = StreamController<void>.broadcast();

  Future<bool>? _refreshing;
  Future<void>? _checking;
  int _generation = 0;
  int _clearedGeneration = 0;

  /// Muda quando os cookies são trocados ou apagados. Resposta de um pedido
  /// feito antes disso não pode mexer no cookie jar.
  int get generation => _generation;

  /// Pedido feito antes de um logout ou expiração: não pode ser repetido.
  bool belongsToEndedSession(int sentAt) => sentAt < _clearedGeneration;

  Stream<void> get expired => _expired.stream;

  Future<void> get ready async {
    try {
      await _checking;
      await _refreshing;
    } catch (_) {
      // O pedido segue e trata o próprio erro.
    }
  }

  /// Chamado ao abrir e ao retomar o app: só `/auth/refresh` estende a sessão.
  Future<void> refreshIfStale() =>
      _checking ??= _checkAndRefresh().whenComplete(() => _checking = null);

  Future<void> _checkAndRefresh() async {
    try {
      final last = DateTime.tryParse(
        await _storage.read(_lastRefreshKey) ?? '',
      );
      if (last != null && _now().difference(last) < refreshInterval) return;
      await refresh();
    } catch (_) {
      // Sem rede, servidor fora ou armazenamento indisponível: a sessão
      // continua e tenta de novo depois.
    }
  }

  /// `false` quando não há sessão para renovar ou o servidor a recusou.
  Future<bool> refresh() =>
      _refreshing ??= _refresh().whenComplete(() => _refreshing = null);

  Future<bool> _refresh() async {
    if (!await _hasSession()) return false;
    final startedAt = _generation;
    try {
      await _dio.post<dynamic>(
        refreshPath,
        options: Options(extra: {skipSessionKey: true}),
      );
    } on DioException catch (error) {
      if (belongsToEndedSession(startedAt)) return false;
      if (error.response?.statusCode != 401) rethrow;
      await expire();
      return false;
    }
    if (belongsToEndedSession(startedAt)) return false;
    _generation++;
    await _storage.write(_lastRefreshKey, _now().toIso8601String());
    return true;
  }

  Future<bool> _hasSession() async {
    final uri = Uri.parse('${_dio.options.baseUrl}$refreshPath');
    final cookies = await _cookieJar.loadForRequest(uri);
    return cookies.any(
      (cookie) => cookie.name == 'refreshToken' && cookie.value.isNotEmpty,
    );
  }

  Future<void> clear() async {
    _clearedGeneration = ++_generation;
    // Os cookies primeiro: são eles que mantêm a pessoa logada.
    try {
      await _cookieJar.deleteAll();
    } finally {
      await _storage.delete(_lastRefreshKey);
    }
  }

  Future<void> expire() async {
    await clear();
    _expired.add(null);
  }
}

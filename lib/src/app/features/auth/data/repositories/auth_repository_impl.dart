import 'package:result_dart/result_dart.dart';

import '../../../../../core/client_http/rest_client_exception.dart';
import '../../../../../core/errors/errors.dart';
import '../../../../../core/session/session_manager.dart';
import '../../domain/dtos/forgot_password_params.dart';
import '../../domain/dtos/login_params.dart';
import '../../domain/dtos/register_params.dart';
import '../../domain/entities/auth_provider.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/errors/auth_exceptions.dart';
import '../../domain/repositories/auth_repository_interface.dart';
import '../datasources/auth_remote_datasource.dart';
import '../datasources/google_sign_in_datasource.dart';
import '../datasources/oauth_browser_datasource.dart';
import '../datasources/pkce.dart';
import '../models/user_model.dart';

class AuthRepositoryImpl implements IAuthRepository {
  AuthRepositoryImpl({
    required AuthRemoteDatasource datasource,
    required OAuthBrowserDatasource browser,
    required GoogleSignInDatasource google,
    required SessionManager session,
    required String apiUrl,
    Pkce Function() pkce = Pkce.generate,
    Duration logoutTimeout = const Duration(seconds: 5),
  })  : _datasource = datasource,
        _browser = browser,
        _google = google,
        _session = session,
        _apiUrl = apiUrl,
        _pkce = pkce,
        _logoutTimeout = logoutTimeout;

  static const wrongCredentials =
      'Não foi possível entrar. Confira o e-mail e a senha.';
  static const cancelled = 'Login cancelado.';
  static const providerFailed = 'Não foi possível entrar.';
  static const _providerErrors = {
    'access_denied': cancelled,
    'email_not_verified':
        'O e-mail dessa conta não foi verificado no provedor. Verifique lá e tente de novo.',
    'account_suspended': 'Esta conta está suspensa. Fale com o suporte.',
    'rate_limited':
        'O login por esse provedor está temporariamente indisponível. Tente de novo em alguns minutos ou entre com outro método.',
    'invalid_state': 'A sessão de login expirou. Tente de novo.',
  };

  final AuthRemoteDatasource _datasource;
  final OAuthBrowserDatasource _browser;
  final GoogleSignInDatasource _google;
  final SessionManager _session;
  final String _apiUrl;
  final Pkce Function() _pkce;
  final Duration _logoutTimeout;

  @override
  AsyncResult<UserEntity> currentUser() => _guard(_me);

  Future<UserEntity> _me() async {
    final response = await _datasource.me();
    return UserModel.fromMap(
      (response.data as Map)['user'] as Map<String, dynamic>,
    );
  }

  /// Depois de a API aceitar o login os cookies já estão no aparelho: se o
  /// perfil não vier, eles não podem ficar para trás.
  Future<UserEntity> _meOrDiscard() async {
    try {
      return await _me();
    } catch (_) {
      await _session.clear();
      rethrow;
    }
  }

  @override
  AsyncResult<UserEntity> login(LoginParams params) => _guard(() async {
        try {
          await _datasource.login(params.toJson());
        } on RestClientException catch (error) {
          if (error.statusCode != 400) rethrow;
          throw const WrongCredentialsException(message: wrongCredentials);
        }
        return _meOrDiscard();
      });

  @override
  AsyncResult<String> register(RegisterParams params) => _guard(() async {
        await _datasource.register(params.toJson());
        return params.email;
      });

  @override
  AsyncResult<String> forgotPassword(ForgotPasswordParams params) =>
      _guard(() async {
        await _datasource.forgotPassword(params.toJson());
        return params.email;
      });

  @override
  AsyncResult<UserEntity> loginWithProvider(
    AuthProvider provider, {
    required bool acceptedTerms,
  }) =>
      _guard(() async {
        if (provider == AuthProvider.google) {
          return _loginWithGoogle(acceptedTerms);
        }
        final pkce = _pkce();
        final back = await _browser.open(
          Uri.parse('$_apiUrl/auth/${provider.name}').replace(
            queryParameters: {
              'client': 'app',
              'code_challenge': pkce.challenge,
              if (acceptedTerms) 'acceptedTerms': 'true',
            },
          ),
        );
        if (back == null) throw const DefaultException(message: cancelled);

        final error = back.queryParameters['error'];
        if (error == 'terms_required') {
          throw const TermsRequiredException();
        }
        if (error == 'account_suspended') {
          throw SuspendedException(message: _providerErrors[error]!);
        }
        final code = back.queryParameters['code'];
        if (error != null || code == null) {
          throw DefaultException(
            message: _providerErrors[error] ?? providerFailed,
          );
        }
        await _datasource.exchange(code, pkce.verifier);
        return _meOrDiscard();
      });

  Future<UserEntity> _loginWithGoogle(bool acceptedTerms) async {
    final idToken = await _google.idToken();
    if (idToken == null) throw const DefaultException(message: cancelled);
    try {
      await _datasource.googleLogin(idToken, acceptedTerms: acceptedTerms);
    } on RestClientException catch (error) {
      final data = error.data;
      final code = data is Map ? data['code'] : null;
      if (code == 'terms_required') throw const TermsRequiredException();
      if (code == 'account_suspended') {
        throw SuspendedException(message: _providerErrors[code]!);
      }
      // Sem o status: todo 403 que sobra seria lido como conta suspensa.
      if (code == 'email_not_verified') {
        throw DefaultException(message: _providerErrors[code]!);
      }
      rethrow;
    }
    return _meOrDiscard();
  }

  /// O aparelho esquece a sessão mesmo sem rede ou com o servidor lento.
  @override
  AsyncResult<Unit> logout() => _guard(() async {
        try {
          await _bestEffort(_datasource.logout);
          await _bestEffort(_google.signOut);
        } finally {
          await _session.clear();
        }
        return unit;
      });

  /// Sem resposta, o refresh token vence sozinho.
  Future<void> _bestEffort(Future<void> Function() action) async {
    try {
      await action().timeout(_logoutTimeout);
    } catch (_) {}
  }

  Future<Result<T>> _guard<T extends Object>(
    Future<T> Function() action,
  ) async {
    try {
      return Success(await action());
    } on BaseException catch (error) {
      return Failure(
        error is RestClientException
            ? DefaultException(
                message: error.message,
                statusCode: error.statusCode,
                data: error.data,
              )
            : error,
      );
    } catch (error, stack) {
      return Failure(
        DefaultException(message: providerFailed, stackTracing: stack),
      );
    }
  }
}

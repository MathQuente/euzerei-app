import '../../../../../core/client_http/client_http.dart';

class AuthRemoteDatasource {
  AuthRemoteDatasource({required IRestClient client}) : _client = client;

  /// Pede à API a sessão longa do app.
  static const appHeaders = {'x-client': 'app'};

  final IRestClient _client;

  Future<RestClientResponse> me() =>
      _client.get(RestClientRequest(path: '/users/me'));

  Future<void> login(Map<String, dynamic> body) => _client.post(
        RestClientRequest(
          path: '/auth/login',
          data: body,
          headers: appHeaders,
        ),
      );

  Future<void> exchange(String code, String codeVerifier) => _client.post(
        RestClientRequest(
          path: '/auth/app/exchange',
          data: {'code': code, 'codeVerifier': codeVerifier},
          headers: appHeaders,
        ),
      );

  Future<void> googleLogin(String idToken, {required bool acceptedTerms}) =>
      _client.post(
        RestClientRequest(
          path: '/auth/app/google',
          data: {'idToken': idToken, 'acceptedTerms': acceptedTerms},
          headers: appHeaders,
        ),
      );

  Future<void> register(Map<String, dynamic> body) =>
      _client.post(RestClientRequest(path: '/auth/register', data: body));

  Future<void> forgotPassword(Map<String, dynamic> body) => _client
      .post(RestClientRequest(path: '/auth/forgot-password', data: body));

  Future<void> logout() =>
      _client.post(RestClientRequest(path: '/auth/logout'));
}

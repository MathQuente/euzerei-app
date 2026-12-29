import 'package:dio/dio.dart';
import 'package:euzerei/src/core/client_http/dio/rest_client_dio_impl.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  DioException bad(int status, Object? data) {
    final options = RequestOptions(path: '/x');
    return DioException.badResponse(
      statusCode: status,
      requestOptions: options,
      response: Response(
        requestOptions: options,
        statusCode: status,
        data: data,
      ),
    );
  }

  String message(int status, Object? data) =>
      toRestClientException(bad(status, data)).message;

  test('usa o primeiro erro de campo', () {
    expect(
      message(400, {
        'message': 'Invalid input',
        'error': {
          'email': ['E-mail inválido'],
        },
      }),
      'E-mail inválido',
    );
  });

  test('usa a mensagem do problem+json', () {
    expect(message(400, {'message': 'A senha atual está incorreta.'}),
        'A senha atual está incorreta.');
  });

  test('não mostra detalhe interno de erro 500', () {
    expect(message(500, {'message': 'Internal server error'}),
        'Algo deu errado. Tente de novo.');
  });

  test('429 pede para aguardar', () {
    expect(message(429, {'message': 'Rate limit'}), contains('Muitas'));
  });

  test('sem conexão e timeout têm mensagem própria', () {
    final options = RequestOptions(path: '/x');

    expect(
      toRestClientException(
        DioException.connectionError(requestOptions: options, reason: 'x'),
      ).message,
      startsWith('Sem conexão'),
    );
    expect(
      toRestClientException(
        DioException.receiveTimeout(
          timeout: Duration.zero,
          requestOptions: options,
        ),
      ).message,
      startsWith('O servidor demorou'),
    );
  });

  test('preserva status e corpo', () {
    final error = toRestClientException(
      bad(403, {'status': 'reauth_required'}),
    );

    expect(error.statusCode, 403);
    expect(error.data, {'status': 'reauth_required'});
  });
}

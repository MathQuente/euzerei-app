import 'package:euzerei/src/core/client_http/dio/dio_factory.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('fora do debug só aceita https', () {
    expect(
      () => DioFactory.create('http://api.test', allowHttp: false),
      throwsArgumentError,
    );
    expect(
      DioFactory.create('https://api.test', allowHttp: false).options.baseUrl,
      'https://api.test',
    );
    expect(
      DioFactory.create('http://localhost:5173/api', allowHttp: true)
          .options
          .baseUrl,
      'http://localhost:5173/api',
    );
  });
}

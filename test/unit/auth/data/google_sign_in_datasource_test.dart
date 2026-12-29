import 'package:euzerei/src/app/features/auth/data/datasources/google_sign_in_datasource.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:mocktail/mocktail.dart';

class MockGoogleSignIn extends Mock implements GoogleSignIn {}

void main() {
  late MockGoogleSignIn google;
  late GoogleSignInDatasource datasource;

  setUp(() {
    google = MockGoogleSignIn();
    datasource = GoogleSignInDatasource(
      serverClientId: 'web',
      googleSignIn: google,
    );
    when(() => google.initialize(serverClientId: 'web'))
        .thenAnswer((_) async {});
  });

  void fail(String? description) => when(() => google.authenticate()).thenThrow(
        GoogleSignInException(
          code: GoogleSignInExceptionCode.canceled,
          description: description,
        ),
      );

  test('falha ao inicializar é tentada de novo', () async {
    var calls = 0;
    when(() => google.initialize(serverClientId: 'web')).thenAnswer((_) async {
      if (++calls == 1) throw StateError('passageira');
    });
    fail(null);

    await expectLater(datasource.idToken(), throwsStateError);
    expect(await datasource.idToken(), isNull);
    expect(calls, 2);
  });

  test('desistir devolve null', () async {
    for (final description in [null, 'activity is cancelled by the user']) {
      fail(description);
      expect(await datasource.idToken(), isNull);
    }
  });

  test('recusa do Android disfarçada de cancelamento é erro', () async {
    fail('[16] Account reauth failed.');

    await expectLater(
      datasource.idToken(),
      throwsA(isA<GoogleSignInException>()),
    );
  });
}

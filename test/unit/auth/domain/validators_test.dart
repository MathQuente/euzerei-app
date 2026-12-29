import 'package:euzerei/src/app/features/auth/domain/dtos/forgot_password_params.dart';
import 'package:euzerei/src/app/features/auth/domain/dtos/login_params.dart';
import 'package:euzerei/src/app/features/auth/domain/dtos/register_params.dart';
import 'package:euzerei/src/app/features/auth/domain/validators/forgot_password_params_validators.dart';
import 'package:euzerei/src/app/features/auth/domain/validators/login_params_validators.dart';
import 'package:euzerei/src/app/features/auth/domain/validators/register_params_validators.dart';
import 'package:flutter_test/flutter_test.dart';

bool register({
  String email = 'ana@exemplo.com',
  String password = 'senha-boa',
  bool terms = true,
}) =>
    RegisterParamsValidators()
        .validate(RegisterParams(
          email: email,
          password: password,
          acceptedTerms: terms,
        ))
        .isValid;

void main() {
  test('cadastro aceita dados válidos', () => expect(register(), isTrue));

  test('cadastro recusa e-mail, senha e termos inválidos', () {
    expect(register(email: 'ana'), isFalse);
    expect(register(email: 'ana@exemplo'), isFalse);
    expect(register(terms: false), isFalse);
  });

  test('a senha vai de 8 caracteres a 72 bytes', () {
    expect(register(password: 'a' * 7), isFalse);
    expect(register(password: 'a' * 8), isTrue);
    expect(register(password: 'a' * 72), isTrue);
    expect(register(password: 'a' * 73), isFalse);
    expect(register(password: 'ã' * 37), isFalse);
  });

  test('login e recuperação exigem e-mail; login exige senha', () {
    final login = LoginParamsValidators();
    expect(
      login.validate(LoginParams(email: 'a@b.co', password: 'x')).isValid,
      isTrue,
    );
    expect(login.validate(LoginParams(email: 'a@b.co')).isValid, isFalse);
    expect(login.validate(LoginParams(password: 'x')).isValid, isFalse);
    expect(
      ForgotPasswordParamsValidators()
          .validate(ForgotPasswordParams(email: 'nada'))
          .isValid,
      isFalse,
    );
  });
}

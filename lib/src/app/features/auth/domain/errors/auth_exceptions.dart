import '../../../../../core/errors/errors.dart';

class WrongCredentialsException extends BaseException {
  const WrongCredentialsException({required super.message});
}

class SuspendedException extends BaseException {
  const SuspendedException({required super.message, super.statusCode});
}

/// Login por provedor sem conta: falta aceitar os Termos para criá-la.
class TermsRequiredException extends BaseException {
  const TermsRequiredException()
      : super(
          message:
              'Ainda não existe conta para esse login. Marque a caixa abaixo e continue com Google ou Discord para criar uma.',
        );
}

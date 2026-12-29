import 'package:euzerei/src/core/errors/credentials_validation_exception.dart';
import 'package:lucid_validation/lucid_validation.dart';
import 'package:result_dart/result_dart.dart';

extension LucidValidatorExtensions<T extends Object> on LucidValidator<T> {
  AsyncResult<T> validateResult(T object) async {
    final result = validate(object);
    if (result.isValid) {
      return Success(object);
    }

    return Failure(
      CredentialsValidationException(message: result.exceptions.first.message),
    );
  }
}

import 'package:result_dart/result_dart.dart';

import '../../../../../core/interfaces/usecase_interface.dart';
import '../../../../../core/extensions/lucid_validator_extensions.dart';
import '../dtos/forgot_password_params.dart';
import '../validators/forgot_password_params_validators.dart';
import '../repositories/auth_repository_interface.dart';

class ForgotPasswordUsecase implements UseCase<String, ForgotPasswordParams> {
  ForgotPasswordUsecase({required IAuthRepository repository})
      : _repository = repository;

  final IAuthRepository _repository;

  @override
  AsyncResult<String> call(ForgotPasswordParams params) =>
      ForgotPasswordParamsValidators()
          .validateResult(params)
          .flatMap(_repository.forgotPassword);
}

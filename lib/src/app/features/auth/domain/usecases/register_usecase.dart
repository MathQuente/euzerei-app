import 'package:result_dart/result_dart.dart';

import '../../../../../core/interfaces/usecase_interface.dart';
import '../../../../../core/extensions/lucid_validator_extensions.dart';
import '../dtos/register_params.dart';
import '../validators/register_params_validators.dart';
import '../repositories/auth_repository_interface.dart';

class RegisterUsecase implements UseCase<String, RegisterParams> {
  RegisterUsecase({required IAuthRepository repository})
      : _repository = repository;

  final IAuthRepository _repository;

  @override
  AsyncResult<String> call(RegisterParams params) => RegisterParamsValidators()
      .validateResult(params)
      .flatMap(_repository.register);
}

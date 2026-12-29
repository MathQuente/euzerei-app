import 'package:result_dart/result_dart.dart';

import '../../../../../core/interfaces/usecase_interface.dart';
import '../../../../../core/extensions/lucid_validator_extensions.dart';
import '../dtos/login_params.dart';
import '../entities/user_entity.dart';
import '../validators/login_params_validators.dart';
import '../repositories/auth_repository_interface.dart';

class LoginUsecase implements UseCase<UserEntity, LoginParams> {
  LoginUsecase({required IAuthRepository repository})
      : _repository = repository;

  final IAuthRepository _repository;

  @override
  AsyncResult<UserEntity> call(LoginParams params) =>
      LoginParamsValidators().validateResult(params).flatMap(_repository.login);
}

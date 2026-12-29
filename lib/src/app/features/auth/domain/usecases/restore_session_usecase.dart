import 'package:result_dart/result_dart.dart';

import '../../../../../core/interfaces/usecase_interface.dart';
import '../entities/user_entity.dart';
import '../repositories/auth_repository_interface.dart';

class RestoreSessionUsecase implements UseCase<UserEntity, NoParams> {
  RestoreSessionUsecase({required IAuthRepository repository})
      : _repository = repository;

  final IAuthRepository _repository;

  @override
  AsyncResult<UserEntity> call(NoParams params) => _repository.currentUser();
}

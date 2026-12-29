import 'package:result_dart/result_dart.dart';

import '../../../../../core/interfaces/usecase_interface.dart';

import '../repositories/auth_repository_interface.dart';

class LogoutUsecase implements UseCase<Unit, NoParams> {
  LogoutUsecase({required IAuthRepository repository})
      : _repository = repository;

  final IAuthRepository _repository;

  @override
  AsyncResult<Unit> call(NoParams params) => _repository.logout();
}

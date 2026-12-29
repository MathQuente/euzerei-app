import 'package:result_dart/result_dart.dart';

import '../../../../../core/interfaces/usecase_interface.dart';
import '../entities/auth_provider.dart';
import '../entities/user_entity.dart';
import '../repositories/auth_repository_interface.dart';

typedef ProviderLoginParams = ({AuthProvider provider, bool acceptedTerms});

class ProviderLoginUsecase implements UseCase<UserEntity, ProviderLoginParams> {
  ProviderLoginUsecase({required IAuthRepository repository})
      : _repository = repository;

  final IAuthRepository _repository;

  @override
  AsyncResult<UserEntity> call(ProviderLoginParams params) =>
      _repository.loginWithProvider(
        params.provider,
        acceptedTerms: params.acceptedTerms,
      );
}

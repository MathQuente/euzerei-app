import 'package:result_dart/result_dart.dart';

import '../dtos/forgot_password_params.dart';
import '../dtos/login_params.dart';
import '../dtos/register_params.dart';
import '../entities/auth_provider.dart';
import '../entities/user_entity.dart';

abstract interface class IAuthRepository {
  AsyncResult<UserEntity> currentUser();

  AsyncResult<UserEntity> login(LoginParams params);

  /// Devolve o e-mail para onde o link foi pedido.
  AsyncResult<String> register(RegisterParams params);

  AsyncResult<UserEntity> loginWithProvider(
    AuthProvider provider, {
    required bool acceptedTerms,
  });

  AsyncResult<String> forgotPassword(ForgotPasswordParams params);

  AsyncResult<Unit> logout();
}

import 'dart:async';

import 'package:euzerei/src/app/features/auth/domain/entities/user_entity.dart';
import 'package:euzerei/src/app/features/auth/domain/repositories/auth_repository_interface.dart';
import 'package:euzerei/src/app/features/auth/domain/usecases/forgot_password_usecase.dart';
import 'package:euzerei/src/app/features/auth/domain/usecases/login_usecase.dart';
import 'package:euzerei/src/app/features/auth/domain/usecases/logout_usecase.dart';
import 'package:euzerei/src/app/features/auth/domain/usecases/provider_login_usecase.dart';
import 'package:euzerei/src/app/features/auth/domain/usecases/register_usecase.dart';
import 'package:euzerei/src/app/features/auth/domain/usecases/restore_session_usecase.dart';
import 'package:euzerei/src/app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:euzerei/src/app/features/auth/presentation/bloc/session_cubit.dart';
import 'package:mocktail/mocktail.dart';

class MockAuthRepository extends Mock implements IAuthRepository {}

const user = UserEntity(id: '1', email: 'ana@exemplo.com', userName: 'ana');

AuthBloc authBloc(IAuthRepository repository) => AuthBloc(
      login: LoginUsecase(repository: repository),
      register: RegisterUsecase(repository: repository),
      forgotPassword: ForgotPasswordUsecase(repository: repository),
      providerLogin: ProviderLoginUsecase(repository: repository),
    );

SessionCubit sessionCubit(
  IAuthRepository repository, [
  Stream<void> expired = const Stream.empty(),
]) =>
    SessionCubit(
      restoreSession: RestoreSessionUsecase(repository: repository),
      logout: LogoutUsecase(repository: repository),
      expired: expired,
    );

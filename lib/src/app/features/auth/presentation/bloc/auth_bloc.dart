import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:result_dart/result_dart.dart';

import '../../../../../core/errors/errors.dart';
import '../../domain/dtos/forgot_password_params.dart';
import '../../domain/dtos/login_params.dart';
import '../../domain/dtos/register_params.dart';
import '../../domain/entities/auth_provider.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/errors/auth_exceptions.dart';
import '../../domain/usecases/forgot_password_usecase.dart';
import '../../domain/usecases/login_usecase.dart';
import '../../domain/usecases/provider_login_usecase.dart';
import '../../domain/usecases/register_usecase.dart';

part 'auth_event.dart';
part 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc({
    required LoginUsecase login,
    required RegisterUsecase register,
    required ForgotPasswordUsecase forgotPassword,
    required ProviderLoginUsecase providerLogin,
  }) : super(const AuthInitial()) {
    on<AuthLoginRequested>(
      (event, emit) => _run(emit, () => login(event.params), AuthSignedIn.new),
    );
    on<AuthRegisterRequested>(
      (event, emit) =>
          _run(emit, () => register(event.params), AuthRegistrationSent.new),
    );
    on<AuthForgotPasswordRequested>(
      (event, emit) =>
          _run(emit, () => forgotPassword(event.params), AuthResetSent.new),
    );
    on<AuthProviderRequested>(
      (event, emit) => _run(
        emit,
        () => providerLogin(
          (provider: event.provider, acceptedTerms: event.acceptedTerms),
        ),
        AuthSignedIn.new,
        provider: event.provider,
      ),
    );
    on<AuthEdited>((event, emit) {
      if (state is AuthWrongCredentials) emit(const AuthInitial());
    });
  }

  /// Toque repetido enquanto um pedido corre é ignorado.
  bool _busy = false;

  Future<void> _run<T extends Object>(
    Emitter<AuthState> emit,
    AsyncResult<T> Function() action,
    AuthState Function(T value) done, {
    AuthProvider? provider,
  }) async {
    if (_busy) return;
    _busy = true;
    emit(AuthLoading(provider));
    try {
      final result = await action();
      result.fold(
        (value) => emit(done(value)),
        (error) => emit(_failure(error as BaseException)),
      );
    } finally {
      _busy = false;
    }
  }

  AuthState _failure(BaseException error) => switch (error) {
        WrongCredentialsException() => AuthWrongCredentials(error.message),
        TermsRequiredException() => AuthTermsRequired(error.message),
        SuspendedException() => AuthSuspended(error.message),
        _ when error.statusCode == 403 => AuthSuspended(error.message),
        _ => AuthFailure(error.message),
      };
}

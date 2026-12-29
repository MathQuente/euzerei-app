import 'dart:async';

import 'package:euzerei/src/app/features/auth/domain/dtos/login_params.dart';
import 'package:euzerei/src/app/features/auth/domain/dtos/register_params.dart';
import 'package:euzerei/src/app/features/auth/domain/entities/auth_provider.dart';
import 'package:euzerei/src/app/features/auth/domain/entities/user_entity.dart';
import 'package:euzerei/src/app/features/auth/domain/errors/auth_exceptions.dart';
import 'package:euzerei/src/app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:euzerei/src/app/features/auth/presentation/bloc/session_cubit.dart';
import 'package:euzerei/src/core/errors/errors.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:result_dart/result_dart.dart';

import '../fakes.dart';

void main() {
  late MockAuthRepository repository;

  setUpAll(() {
    registerFallbackValue(LoginParams());
    registerFallbackValue(RegisterParams());
    registerFallbackValue(AuthProvider.google);
  });

  setUp(() => repository = MockAuthRepository());

  final valid = LoginParams(email: 'ana@exemplo.com', password: 'x');

  Future<List<AuthState>> run(
    List<AuthEvent> events,
  ) async {
    final bloc = authBloc(repository);
    final states = <AuthState>[];
    final sub = bloc.stream.listen(states.add);
    events.forEach(bloc.add);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    await sub.cancel();
    await bloc.close();
    return states;
  }

  void loginFails(BaseException error) => when(() => repository.login(any()))
      .thenAnswer((_) async => Failure(error));

  test('cada erro vira o estado certo', () async {
    final cases = <BaseException, TypeMatcher<AuthState>>{
      const WrongCredentialsException(message: 'm'):
          isA<AuthWrongCredentials>(),
      const DefaultException(message: 'm', statusCode: 403):
          isA<AuthSuspended>(),
      const SuspendedException(message: 'm2'): isA<AuthSuspended>(),
      const TermsRequiredException(): isA<AuthTermsRequired>(),
      const DefaultException(message: 'm', statusCode: 429): isA<AuthFailure>(),
    };
    for (final MapEntry(:key, :value) in cases.entries) {
      loginFails(key);
      final states = await run([AuthLoginRequested(valid)]);
      expect(states, [const AuthLoading(), value], reason: key.message);
    }
  });

  test('parâmetro inválido não chega ao repositório', () async {
    final states = await run([AuthLoginRequested(LoginParams())]);

    expect(states.last, const AuthFailure('E-mail inválido'));
    verifyNever(() => repository.login(any()));
  });

  test('toque repetido durante o envio é ignorado', () async {
    final answer = Completer<Result<UserEntity>>();
    when(() => repository.login(any())).thenAnswer((_) => answer.future);
    final bloc = authBloc(repository)
      ..add(AuthLoginRequested(valid))
      ..add(AuthLoginRequested(valid));
    await Future<void>.delayed(const Duration(milliseconds: 10));
    answer.complete(const Success(user));
    await Future<void>.delayed(const Duration(milliseconds: 10));

    verify(() => repository.login(any())).called(1);
    expect(bloc.state, const AuthSignedIn(user));
    await bloc.close();
  });

  test('editar o campo tira o erro de credencial, e só ele', () async {
    loginFails(const WrongCredentialsException(message: 'm'));
    var states = await run([AuthLoginRequested(valid)]);
    expect(states.last, isA<AuthWrongCredentials>());

    final bloc = authBloc(repository)..add(AuthLoginRequested(valid));
    await Future<void>.delayed(const Duration(milliseconds: 10));
    bloc.add(const AuthEdited());
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(bloc.state, const AuthInitial());
    await bloc.close();

    loginFails(const DefaultException(message: 'm', statusCode: 403));
    final suspended = authBloc(repository)..add(AuthLoginRequested(valid));
    await Future<void>.delayed(const Duration(milliseconds: 10));
    suspended.add(const AuthEdited());
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(suspended.state, isA<AuthSuspended>());
    await suspended.close();
  });

  group('sessão', () {
    void me(Result<UserEntity> result) =>
        when(repository.currentUser).thenAnswer((_) async => result);

    Failure<UserEntity, Exception> status(int? code) =>
        Failure(DefaultException(message: 'msg', statusCode: code));

    test('restaurar leva cada resposta ao seu estado', () async {
      final cases = <Result<UserEntity>, SessionState>{
        const Success(user): const SessionSignedIn(user),
        status(401): const SessionSignedOut(),
        status(403): const SessionSignedOut(notice: 'msg', isError: true),
        status(500): const SessionOffline('msg'),
        status(null): const SessionOffline('msg'),
      };
      for (final MapEntry(:key, :value) in cases.entries) {
        me(key);
        final cubit = sessionCubit(repository);
        await cubit.restore();
        expect(cubit.state, value);
        await cubit.close();
      }
    });

    test('sessão que venceu enquanto conferia mostra o aviso', () async {
      final expired = StreamController<void>.broadcast();
      final cubit = sessionCubit(repository, expired.stream);
      when(repository.currentUser).thenAnswer((_) async {
        expired.add(null);
        await Future<void>.delayed(Duration.zero);
        return status(401);
      });

      await cubit.restore();

      expect(cubit.state,
          const SessionSignedOut(notice: SessionCubit.endedNotice));
      await cubit.close();
    });

    test('sair só conta como saído se o aparelho apagou a sessão', () async {
      final cubit = sessionCubit(repository)..signedIn(user);
      when(repository.logout).thenAnswer(
        (_) async => const Failure(DefaultException(message: 'm')),
      );
      await cubit.logout();
      expect(cubit.state, const SessionSignedIn(user));

      when(repository.logout).thenAnswer((_) async => const Success(unit));
      await cubit.logout();
      expect(cubit.state, const SessionSignedOut());
      await cubit.close();
    });

    test('expirar só afeta quem está logado', () async {
      final expired = StreamController<void>.broadcast();
      final cubit = sessionCubit(repository, expired.stream)..continueAsGuest();
      expired.add(null);
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state, const SessionGuest());

      cubit.signedIn(user);
      expired.add(null);
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state,
          const SessionSignedOut(notice: SessionCubit.endedNotice));
      await cubit.close();
    });

    test('ao voltar para o app, só o 401 encerra', () async {
      final cubit = sessionCubit(repository)..signedIn(user);
      me(status(null));
      await cubit.check();
      expect(cubit.state, const SessionSignedIn(user));

      me(status(401));
      await cubit.check();
      expect(cubit.state,
          const SessionSignedOut(notice: SessionCubit.endedNotice));

      cubit.continueAsGuest();
      clearInteractions(repository);
      await cubit.check();
      verifyNever(repository.currentUser);
      await cubit.close();
    });
  });
}

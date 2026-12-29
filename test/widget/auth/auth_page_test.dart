import 'dart:async';

import 'package:euzerei/routes.dart';
import 'package:euzerei/src/app/features/auth/domain/dtos/login_params.dart';
import 'package:euzerei/src/app/features/auth/domain/dtos/register_params.dart';
import 'package:euzerei/src/app/features/auth/domain/entities/auth_provider.dart';
import 'package:euzerei/src/app/features/auth/domain/entities/user_entity.dart';
import 'package:euzerei/src/app/features/auth/domain/errors/auth_exceptions.dart';
import 'package:euzerei/src/app/features/auth/presentation/bloc/session_cubit.dart';
import 'package:euzerei/src/app/features/auth/presentation/pages/auth_page.dart';
import 'package:euzerei/src/app/features/auth/presentation/widgets/auth_widgets.dart';
import 'package:euzerei/src/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:result_dart/result_dart.dart';

import '../../unit/auth/fakes.dart';

void main() {
  late MockAuthRepository repository;

  setUpAll(() {
    registerFallbackValue(LoginParams());
    registerFallbackValue(RegisterParams());
  });

  setUp(() => repository = MockAuthRepository());

  Future<void> open(WidgetTester tester, {SessionCubit? session}) async {
    // Aparelho pequeno: nada pode estourar.
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider.value(
            value: session ?? (sessionCubit(repository)..showSignIn()),
          ),
          BlocProvider(create: (_) => authBloc(repository)),
        ],
        child: MaterialApp(theme: buildAppTheme(), home: const AuthPage()),
      ),
    );
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Finder button(String label) => find.widgetWithText(FilledButton, label);
  Finder field(String key) => find.byKey(ValueKey(key));

  testWidgets('credencial errada mostra uma mensagem só', (tester) async {
    when(() => repository.login(any())).thenAnswer(
      (_) async => const Failure(WrongCredentialsException(message: 'Errado.')),
    );
    await open(tester);

    await tester.enterText(field('email'), 'ana@exemplo.com');
    await tester.enterText(field('password'), 'x');
    await tap(tester, button('Entrar'));

    expect(find.text('Errado.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('sem aceitar os termos, não cadastra nem usa provedor',
      (tester) async {
    await open(tester);
    await tap(tester, find.text('CRIAR CONTA'));

    for (final element in find.byType(OutlinedButton).evaluate()) {
      expect((element.widget as OutlinedButton).onPressed, isNull);
    }
    await tester.enterText(field('email'), 'ana@exemplo.com');
    await tester.enterText(field('password'), 'senha-boa');
    await tap(tester, button('Criar conta'));

    expect(find.text('Confirme que aceita os Termos.'), findsOneWidget);
    verifyNever(() => repository.register(any()));

    await tap(tester, find.byType(Checkbox));
    for (final element in find.byType(OutlinedButton).evaluate()) {
      expect((element.widget as OutlinedButton).onPressed, isNotNull);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('o olho da senha é alcançável pelo leitor de tela',
      (tester) async {
    final handle = tester.ensureSemantics();
    await open(tester);

    final eye = tester.getSemantics(find.byTooltip('Mostrar senha'));
    expect(eye.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
    expect(eye.getSemanticsData().label, isNot(contains('Senha')));
    expect(find.bySemanticsLabel(RegExp('^Senha')), findsOneWidget);
    handle.dispose();
  });

  testWidgets('marcar a caixa tira o aviso de termos do provedor',
      (tester) async {
    when(
      () => repository.loginWithProvider(
        AuthProvider.google,
        acceptedTerms: false,
      ),
    ).thenAnswer((_) async => const Failure(TermsRequiredException()));
    await open(tester);
    await tap(tester, find.byKey(const ValueKey(AuthProvider.google)));
    final notice = find.textContaining('Ainda não existe conta');
    expect(notice, findsOneWidget);

    await tap(tester, find.byType(Checkbox));

    expect(notice, findsNothing);
  });

  testWidgets('login demorado trava o botão e avisa que o servidor acorda',
      (tester) async {
    final answer = Completer<Result<UserEntity>>();
    when(() => repository.login(any())).thenAnswer((_) => answer.future);
    await open(tester);
    await tester.enterText(field('email'), 'ana@exemplo.com');
    await tester.enterText(field('password'), 'x');
    await tester.tap(button('Entrar'));
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(seconds: 6));

    expect(find.text(SlowNotice.message), findsOneWidget);
    expect(tester.widget<FilledButton>(button('Entrar')).onPressed, isNull);
    answer.complete(const Success(user));
    await tester.pumpAndSettle();
  });

  testWidgets('sessão encerrada aparece no login', (tester) async {
    final session = sessionCubit(repository)..signedIn(user);
    await open(tester, session: session);
    session.showSignIn();
    session.emit(
      const SessionSignedOut(notice: SessionCubit.endedNotice),
    );
    await tester.pumpAndSettle();

    expect(find.text(SessionCubit.endedNotice), findsOneWidget);
  });

  testWidgets('o aviso de servidor acordando só vem depois de 5 s',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: SlowNotice())),
    );
    await tester.pump(const Duration(seconds: 4));
    expect(find.text(SlowNotice.message), findsNothing);
    await tester.pump(const Duration(seconds: 2));
    expect(find.text(SlowNotice.message), findsOneWidget);
  });

  test('a rota segue o estado da sessão', () {
    String? go(SessionState state, String path, {bool done = true}) =>
        sessionRedirect(state, path, splashDone: done);

    expect(go(const SessionSignedIn(user), '/', done: false), isNull);
    expect(go(const SessionSignedIn(user), '/inicio', done: false), '/');
    expect(go(const SessionChecking(), '/entrar'), '/');
    expect(go(const SessionOffline('m'), '/'), isNull);
    expect(go(const SessionSignedOut(), '/'), '/entrar');
    expect(go(const SessionSignedOut(), '/inicio'), '/entrar');
    expect(go(const SessionSignedOut(), '/esqueci'), isNull);
    expect(go(const SessionSignedOut(), '/confira'), isNull);
    expect(go(const SessionSignedIn(user), '/entrar'), '/inicio');
    expect(go(const SessionGuest(), '/entrar'), '/inicio');
    expect(go(const SessionGuest(), '/inicio'), isNull);
  });
}

import 'package:euzerei/app_widget.dart';
import 'package:euzerei/src/app/features/auth/presentation/widgets/splash_art.dart';
import 'package:euzerei/src/core/DI/dependency_injector.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('o app abre com as dependências reais e mostra a splash',
      (tester) async {
    FlutterSecureStorage.setMockInitialValues({});
    await injector.reset();
    setupDependencyInjector();

    await tester.pumpWidget(const AppWidget());
    await tester.pump(const Duration(seconds: 2));

    expect(find.byType(SplashArt), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

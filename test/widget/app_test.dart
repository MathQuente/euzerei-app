import 'package:euzerei/app_widget.dart';
import 'package:euzerei/src/core/DI/dependency_injector.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('o app abre com as dependências reais e mostra o logo',
      (tester) async {
    FlutterSecureStorage.setMockInitialValues({});
    setupDependencyInjector();

    await tester.pumpWidget(const AppWidget());
    await tester.pumpAndSettle();

    expect(find.byType(SvgPicture), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

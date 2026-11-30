import 'package:flutter_test/flutter_test.dart';
import 'package:yanbal_pedidos/app.dart';

void main() {
  testWidgets('Sin credenciales muestra "Configuración pendiente"',
      (WidgetTester tester) async {
    await tester.pumpWidget(const YanbalApp(configurado: false));

    expect(find.text('Configuración pendiente'), findsOneWidget);
  });
}
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yanbal_pedidos/controllers/auth_controller.dart';
import 'package:yanbal_pedidos/core/utils/validators.dart';
import 'package:yanbal_pedidos/services/auth_service.dart';
import 'package:yanbal_pedidos/views/auth/login_view.dart';

void main() {
  group('Validators', () {
    test('correo obligatorio y con formato válido', () {
      expect(Validators.correo(''), 'El correo es obligatorio');
      expect(Validators.correo('   '), 'El correo es obligatorio');
      expect(Validators.correo('abc'), 'Ingresa un correo válido');
      expect(Validators.correo('a@b'), 'Ingresa un correo válido');
      expect(Validators.correo('consultora.demo@example.com'), isNull);
    });

    test('contraseña obligatoria', () {
      expect(Validators.contrasena(''), 'La contraseña es obligatoria');
      expect(Validators.contrasena(null), 'La contraseña es obligatoria');
      expect(Validators.contrasena('123456'), isNull);
    });
  });

  group('LoginView', () {
    testWidgets('campos vacíos muestran errores de validación',
        (WidgetTester tester) async {
      final controller = AuthController(AuthService());
      await tester.pumpWidget(
        MaterialApp(home: LoginView(controller: controller)),
      );

      await tester.ensureVisible(find.text('Ingresar'));
      await tester.tap(find.text('Ingresar'));
      await tester.pump();

      expect(find.text('El correo es obligatorio'), findsOneWidget);
      expect(find.text('La contraseña es obligatoria'), findsOneWidget);
    });

    testWidgets('correo con formato inválido muestra error',
        (WidgetTester tester) async {
      final controller = AuthController(AuthService());
      await tester.pumpWidget(
        MaterialApp(home: LoginView(controller: controller)),
      );

      await tester.enterText(find.byType(TextFormField).first, 'correo-malo');
      await tester.ensureVisible(find.text('Ingresar'));
      await tester.tap(find.text('Ingresar'));
      await tester.pump();

      expect(find.text('Ingresa un correo válido'), findsOneWidget);
    });
  });
}
import 'package:flutter/material.dart';

import '../../controllers/auth_controller.dart';
import '../admin/admin_home_view.dart';
import '../consultora/consultora_home_view.dart';
import 'login_view.dart';

/// Decide qué pantalla mostrar según la sesión y el rol del usuario.
class AuthGate extends StatelessWidget {
  final AuthController controller;

  const AuthGate({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        return switch (controller.estado) {
          EstadoAuth.iniciando => const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            ),
          EstadoAuth.noAutenticado ||
          EstadoAuth.autenticando =>
            LoginView(controller: controller),
          EstadoAuth.autenticado => _segunRol(),
        };
      },
    );
  }

  Widget _segunRol() {
    final perfil = controller.perfil;
    if (perfil == null) return LoginView(controller: controller);
    if (perfil.esAdministrador) return AdminHomeView(controller: controller);
    if (perfil.esConsultora) return ConsultoraHomeView(controller: controller);
    return LoginView(controller: controller);
  }
}
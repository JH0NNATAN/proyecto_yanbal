import 'package:flutter/material.dart';

import '../../controllers/auth_controller.dart';
import '../shared/perfil_card.dart';

class AdminHomeView extends StatelessWidget {
  final AuthController controller;

  const AdminHomeView({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final perfil = controller.perfil!;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Panel administrativo'),
        actions: [
          IconButton(
            tooltip: 'Cerrar sesión',
            icon: const Icon(Icons.logout),
            onPressed: controller.cerrarSesion,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          PerfilCard(perfil: perfil),
          const SizedBox(height: 16),
          const Text(
            'Próximamente: recepción de pedidos y cambio de estados '
            '(Fase 6).',
          ),
        ],
      ),
    );
  }
}
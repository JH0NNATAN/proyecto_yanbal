import 'package:flutter/material.dart';

import '../../controllers/auth_controller.dart';
import '../shared/perfil_card.dart';

class ConsultoraHomeView extends StatelessWidget {
  final AuthController controller;

  const ConsultoraHomeView({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final perfil = controller.perfil!;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mi panel'),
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
            'Próximamente: catálogo, clientes y pedidos '
            '(Fases 3 a 5).',
          ),
        ],
      ),
    );
  }
}
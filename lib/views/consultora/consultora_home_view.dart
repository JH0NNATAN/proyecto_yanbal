import 'package:flutter/material.dart';

import '../../controllers/auth_controller.dart';
import '../shared/perfil_card.dart';
import 'catalogo_view.dart';
import 'clientes_view.dart';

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
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.menu_book_outlined),
              title: const Text('Catálogo digital'),
              subtitle: const Text('Productos, precios y promociones'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const CatalogoView()),
              ),
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.people_outline),
              title: const Text('Mis clientes'),
              subtitle: const Text('Registrar, consultar y editar clientes'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ClientesView()),
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text('Próximamente: pedidos por cliente (Fase 4B) y envío (Fase 5).'),
        ],
      ),
    );
  }
}
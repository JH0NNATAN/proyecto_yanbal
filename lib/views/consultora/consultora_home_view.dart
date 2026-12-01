import 'package:flutter/material.dart';

import '../../controllers/auth_controller.dart';
import '../shared/pedidos_view.dart';
import '../shared/perfil_card.dart';
import 'catalogo_view.dart';
import 'clientes_view.dart';
import 'consolidacion_view.dart';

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
              subtitle: const Text('Clientes y sus pedidos'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ClientesView()),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.send_outlined),
              title: const Text('Consolidar y enviar pedido'),
              subtitle: const Text('Resumen de tus clientes y envío a la empresa'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ConsolidacionView()),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.receipt_long_outlined),
              title: const Text('Historial de pedidos'),
              subtitle: const Text('Consulta el estado de tus pedidos enviados'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const HistorialPedidosView()),
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text('Próximamente: notificaciones (Fase 6B).'),
        ],
      ),
    );
  }
}
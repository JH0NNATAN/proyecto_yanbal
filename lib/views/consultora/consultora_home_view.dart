import 'package:flutter/material.dart';

import '../../controllers/auth_controller.dart';
import '../../controllers/notificaciones_controller.dart';
import '../../services/catalogo_service.dart';
import '../../services/notificacion_service.dart';
import '../../services/seguimiento_service.dart';
import '../shared/pedidos_view.dart';
import '../shared/perfil_card.dart';
import 'catalogo_view.dart';
import 'clientes_view.dart';
import 'consolidacion_view.dart';
import 'notificaciones_view.dart';

class ConsultoraHomeView extends StatefulWidget {
  final AuthController controller;

  const ConsultoraHomeView({super.key, required this.controller});

  @override
  State<ConsultoraHomeView> createState() => _ConsultoraHomeViewState();
}

class _ConsultoraHomeViewState extends State<ConsultoraHomeView> {
  late final NotificacionesController _notificaciones;

  @override
  void initState() {
    super.initState();
    _notificaciones = NotificacionesController(
      SeguimientoService(),
      CatalogoService(),
      NotificacionService(),
    );
    _notificaciones.iniciar(widget.controller.perfil!.id);
  }

  @override
  void dispose() {
    _notificaciones.dispose();
    super.dispose();
  }

  void _abrir(Widget pantalla) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => pantalla));
  }

  @override
  Widget build(BuildContext context) {
    final perfil = widget.controller.perfil!;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mi panel'),
        actions: [
          ListenableBuilder(
            listenable: _notificaciones,
            builder: (context, _) {
              final pendientes = _notificaciones.noLeidas;
              return IconButton(
                tooltip: 'Notificaciones',
                icon: Badge(
                  isLabelVisible: pendientes > 0,
                  label: Text('$pendientes'),
                  child: const Icon(Icons.notifications_outlined),
                ),
                onPressed: () =>
                    _abrir(NotificacionesView(controller: _notificaciones)),
              );
            },
          ),
          IconButton(
            tooltip: 'Cerrar sesión',
            icon: const Icon(Icons.logout),
            onPressed: widget.controller.cerrarSesion,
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
              onTap: () => _abrir(const CatalogoView()),
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.people_outline),
              title: const Text('Mis clientes'),
              subtitle: const Text('Clientes y sus pedidos'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _abrir(const ClientesView()),
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.send_outlined),
              title: const Text('Consolidar y enviar pedido'),
              subtitle: const Text('Resumen de tus clientes y envío a la empresa'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () =>
                  _abrir(ConsolidacionView(notificaciones: _notificaciones)),
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.receipt_long_outlined),
              title: const Text('Historial de pedidos'),
              subtitle: const Text('Consulta el estado de tus pedidos enviados'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _abrir(const HistorialPedidosView()),
            ),
          ),
        ],
      ),
    );
  }
}
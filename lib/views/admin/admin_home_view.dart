import 'package:flutter/material.dart';

import '../../controllers/auth_controller.dart';
import '../../controllers/pedidos_controller.dart';
import '../../core/constants/app_constants.dart';
import '../../services/pedido_service.dart';
import '../shared/estado_chip.dart';
import '../shared/pedidos_view.dart';
import '../shared/perfil_card.dart';

class AdminHomeView extends StatefulWidget {
  final AuthController controller;

  const AdminHomeView({super.key, required this.controller});

  @override
  State<AdminHomeView> createState() => _AdminHomeViewState();
}

class _AdminHomeViewState extends State<AdminHomeView> {
  late final PedidosController _pedidos;

  @override
  void initState() {
    super.initState();
    _pedidos = PedidosController(PedidoService());
    _pedidos.cargar();
  }

  @override
  void dispose() {
    _pedidos.dispose();
    super.dispose();
  }

  Future<void> _abrirLista(String? filtro) async {
    _pedidos.filtrar(filtro);
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => PedidosView(
          controller: _pedidos,
          esAdmin: true,
          titulo: 'Pedidos recibidos',
        ),
      ),
    );
    if (mounted) _pedidos.cargar(silencioso: true);
  }

  @override
  Widget build(BuildContext context) {
    final perfil = widget.controller.perfil!;
    final tema = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Panel administrativo'),
        actions: [
          IconButton(
            tooltip: 'Cerrar sesión',
            icon: const Icon(Icons.logout),
            onPressed: widget.controller.cerrarSesion,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => _pedidos.cargar(silencioso: true),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            PerfilCard(perfil: perfil),
            const SizedBox(height: 16),
            Text(
              'Pedidos por estado',
              style: tema.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            ListenableBuilder(
              listenable: _pedidos,
              builder: (context, _) {
                if (_pedidos.estado == EstadoListaPedidos.cargando) {
                  return const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                if (_pedidos.estado == EstadoListaPedidos.error) {
                  return Column(
                    children: [
                      Text(_pedidos.mensajeError ?? 'Ocurrió un error.'),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: _pedidos.cargar,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Reintentar'),
                      ),
                    ],
                  );
                }
                return Column(
                  children: [
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      childAspectRatio: 1.5,
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                      children: [
                        for (final e in EstadosPedido.todos)
                          _TarjetaEstado(
                            estado: e,
                            cantidad: _pedidos.contar(e),
                            onTap: () => _abrirLista(e),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Card(
                      margin: EdgeInsets.zero,
                      child: ListTile(
                        leading: const Icon(Icons.receipt_long_outlined),
                        title: const Text('Ver todos los pedidos'),
                        subtitle: Text('${_pedidos.contar(null)} en total'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => _abrirLista(null),
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _TarjetaEstado extends StatelessWidget {
  final String estado;
  final int cantidad;
  final VoidCallback onTap;

  const _TarjetaEstado({
    required this.estado,
    required this.cantidad,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final color = colorEstado(estado);

    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(iconoEstado(estado), color: color),
              const Spacer(),
              Text(
                '$cantidad',
                style: tema.textTheme.headlineMedium
                    ?.copyWith(fontWeight: FontWeight.w800, color: color),
              ),
              Text(estado, style: tema.textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}
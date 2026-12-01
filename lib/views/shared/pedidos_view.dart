import 'package:flutter/material.dart';

import '../../controllers/pedidos_controller.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/formatters.dart';
import '../../models/pedido.dart';
import '../../services/pedido_service.dart';
import 'estado_chip.dart';
import 'pedido_detalle_view.dart';

/// Historial de pedidos de la consultora (crea y libera su propio controlador).
class HistorialPedidosView extends StatefulWidget {
  const HistorialPedidosView({super.key});

  @override
  State<HistorialPedidosView> createState() => _HistorialPedidosViewState();
}

class _HistorialPedidosViewState extends State<HistorialPedidosView> {
  late final PedidosController _controller;

  @override
  void initState() {
    super.initState();
    _controller = PedidosController(PedidoService());
    _controller.cargar();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PedidosView(
      controller: _controller,
      esAdmin: false,
      titulo: 'Historial de pedidos',
    );
  }
}

/// Lista de pedidos con filtro por estado (consultora o administrador).
class PedidosView extends StatelessWidget {
  final PedidosController controller;
  final bool esAdmin;
  final String titulo;

  const PedidosView({
    super.key,
    required this.controller,
    required this.esAdmin,
    required this.titulo,
  });

  Future<void> _abrirDetalle(BuildContext context, Pedido pedido) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => PedidoDetalleView(pedidoId: pedido.id, esAdmin: esAdmin),
      ),
    );
    controller.cargar(silencioso: true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(titulo)),
      body: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          return switch (controller.estado) {
            EstadoListaPedidos.cargando =>
              const Center(child: CircularProgressIndicator()),
            EstadoListaPedidos.error => _mensaje(
                Icons.cloud_off_outlined,
                controller.mensajeError ?? 'Ocurrió un error.',
                conReintento: true,
              ),
            EstadoListaPedidos.vacio => _mensaje(
                Icons.receipt_long_outlined,
                esAdmin
                    ? 'Aún no se han recibido pedidos.'
                    : 'Aún no has enviado pedidos.',
                conReintento: true,
              ),
            EstadoListaPedidos.listo => _contenido(context),
          };
        },
      ),
    );
  }

  Widget _mensaje(IconData icono, String texto, {bool conReintento = false}) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Icon(icono, size: 64),
          const SizedBox(height: 16),
          Text(texto, textAlign: TextAlign.center),
          if (conReintento) ...[
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: controller.cargar,
              icon: const Icon(Icons.refresh),
              label: const Text('Actualizar'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _chip(String etiqueta, String? valor) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text('$etiqueta (${controller.contar(valor)})'),
        selected: controller.filtro == valor,
        onSelected: (_) => controller.filtrar(valor),
      ),
    );
  }

  Widget _contenido(BuildContext context) {
    final tema = Theme.of(context);
    final lista = controller.pedidos;

    return Column(
      children: [
        SizedBox(
          height: 56,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            children: [
              _chip('Todos', null),
              for (final e in EstadosPedido.todos) _chip(e, e),
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => controller.cargar(silencioso: true),
            child: lista.isEmpty
                ? ListView(
                    children: const [
                      SizedBox(height: 80),
                      Icon(Icons.filter_list_off, size: 56),
                      SizedBox(height: 12),
                      Text(
                        'No hay pedidos con ese estado.',
                        textAlign: TextAlign.center,
                      ),
                    ],
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    itemCount: lista.length,
                    itemBuilder: (context, i) {
                      final p = lista[i];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: InkWell(
                          onTap: () => _abrirDetalle(context, p),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        esAdmin
                                            ? (p.consultoraNombre ?? 'Consultora')
                                            : 'Pedido ${numeroPedido(p.id)}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: tema.textTheme.titleSmall
                                            ?.copyWith(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      Text(
                                        esAdmin
                                            ? 'Pedido ${numeroPedido(p.id)} · '
                                                '${formatoFechaHora(p.enviadoAt)}'
                                            : formatoFechaHora(p.enviadoAt),
                                        style: tema.textTheme.bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      formatoBs(p.total),
                                      style: tema.textTheme.titleSmall
                                          ?.copyWith(
                                        fontWeight: FontWeight.w700,
                                        color: tema.colorScheme.primary,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    EstadoChip(estado: p.estado),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }
}
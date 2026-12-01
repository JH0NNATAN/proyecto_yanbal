import 'package:flutter/material.dart';

import '../../controllers/pedido_cliente_controller.dart';
import '../../core/utils/formatters.dart';
import '../../models/cliente.dart';
import '../../models/pedido_cliente.dart';
import '../../services/catalogo_service.dart';
import '../../services/pedido_cliente_service.dart';
import 'catalogo_view.dart';

class PedidoClienteView extends StatefulWidget {
  final Cliente cliente;

  const PedidoClienteView({super.key, required this.cliente});

  @override
  State<PedidoClienteView> createState() => _PedidoClienteViewState();
}

class _PedidoClienteViewState extends State<PedidoClienteView> {
  late final PedidoClienteController _controller;

  @override
  void initState() {
    super.initState();
    _controller = PedidoClienteController(
      PedidoClienteService(),
      CatalogoService(),
      widget.cliente,
    );
    _controller.cargar();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _aviso(String? mensaje) {
    if (mensaje == null || !mounted) return;
    final mensajero = ScaffoldMessenger.of(context);
    mensajero.hideCurrentSnackBar();
    mensajero.showSnackBar(SnackBar(content: Text(mensaje)));
  }

  Future<void> _cambiar(DetallePedidoCliente d, int delta) async {
    _aviso(await _controller.cambiarCantidad(d, d.cantidad + delta));
  }

  Future<void> _quitar(DetallePedidoCliente d) async {
    _aviso(await _controller.quitar(d));
  }

  Future<void> _vaciar() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Vaciar pedido'),
        content: const Text(
          'Se quitarán todos los productos de este pedido. '
          'Esta acción no se puede deshacer.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(minimumSize: const Size(96, 44)),
            child: const Text('Vaciar'),
          ),
        ],
      ),
    );
    if (confirmar != true) return;
    final error = await _controller.vaciar();
    _aviso(error ?? 'Pedido vaciado');
  }

  void _agregarProductos() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => CatalogoView(pedido: _controller)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.cliente.nombreCompleto,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          ListenableBuilder(
            listenable: _controller,
            builder: (context, _) {
              if (_controller.detalles.isEmpty) return const SizedBox.shrink();
              return PopupMenuButton<String>(
                onSelected: (accion) {
                  if (accion == 'vaciar') _vaciar();
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(value: 'vaciar', child: Text('Vaciar pedido')),
                ],
              );
            },
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          return switch (_controller.estado) {
            EstadoPedidoCliente.cargando =>
              const Center(child: CircularProgressIndicator()),
            EstadoPedidoCliente.error => _mensaje(
                Icons.cloud_off_outlined,
                _controller.mensajeError ?? 'Ocurrió un error.',
                conReintento: true,
              ),
            EstadoPedidoCliente.sinCampana => _mensaje(
                Icons.event_busy_outlined,
                'No hay una campaña vigente. No se pueden registrar pedidos.',
              ),
            EstadoPedidoCliente.listo => _contenido(context),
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
              onPressed: _controller.cargar,
              icon: const Icon(Icons.refresh),
              label: const Text('Reintentar'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _contenido(BuildContext context) {
    final tema = Theme.of(context);
    final detalles = _controller.detalles;

    return Column(
      children: [
        if (_controller.ocupado) const LinearProgressIndicator(minHeight: 3),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _controller.campana?.nombre ?? '',
                  style: tema.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                Text(
                  'Pedido en borrador · Tel. ${widget.cliente.telefono}',
                  style: tema.textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: detalles.isEmpty
              ? _mensaje(
                  Icons.shopping_bag_outlined,
                  'Este pedido aún no tiene productos.\n'
                  'Toca "Agregar productos" para empezar.',
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  itemCount: detalles.length,
                  itemBuilder: (context, i) {
                    final d = detalles[i];
                    return _ItemPedido(
                      item: d,
                      ocupado: _controller.ocupado,
                      onMenos: () => _cambiar(d, -1),
                      onMas: () => _cambiar(d, 1),
                      onQuitar: () => _quitar(d),
                    );
                  },
                ),
        ),
        Container(
          decoration: BoxDecoration(
            color: tema.colorScheme.surface,
            boxShadow: const [
              BoxShadow(blurRadius: 8, color: Color(0x22000000)),
            ],
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Text('Total', style: tema.textTheme.titleMedium),
                      const Spacer(),
                      Text(
                        formatoBs(_controller.total),
                        style: tema.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: tema.colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    '${_controller.unidades} unidades en '
                    '${detalles.length} productos',
                    style: tema.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: _controller.ocupado ? null : _agregarProductos,
                    icon: const Icon(Icons.add_shopping_cart),
                    label: const Text('Agregar productos'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ItemPedido extends StatelessWidget {
  final DetallePedidoCliente item;
  final bool ocupado;
  final VoidCallback onMenos;
  final VoidCallback onMas;
  final VoidCallback onQuitar;

  const _ItemPedido({
    required this.item,
    required this.ocupado,
    required this.onMenos,
    required this.onMas,
    required this.onQuitar,
  });

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.productoNombre ?? 'Producto',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: tema.textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    '${item.productoCodigo ?? ''} · '
                    '${formatoBs(item.precioUnitario)} c/u',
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
                  formatoBs(item.subtotal),
                  style: tema.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: tema.colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Disminuir',
                      visualDensity: VisualDensity.compact,
                      onPressed: ocupado || item.cantidad <= 1 ? null : onMenos,
                      icon: const Icon(Icons.remove_circle_outline),
                    ),
                    Text(
                      '${item.cantidad}',
                      style: tema.textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    IconButton(
                      tooltip: 'Aumentar',
                      visualDensity: VisualDensity.compact,
                      onPressed: ocupado ? null : onMas,
                      icon: const Icon(Icons.add_circle_outline),
                    ),
                    IconButton(
                      tooltip: 'Quitar del pedido',
                      visualDensity: VisualDensity.compact,
                      onPressed: ocupado ? null : onQuitar,
                      icon: const Icon(Icons.delete_outline),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
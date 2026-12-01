import 'package:flutter/material.dart';

import '../../controllers/pedido_detalle_controller.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/estado_pedido.dart';
import '../../core/utils/formatters.dart';
import '../../models/pedido.dart';
import '../../services/pedido_service.dart';
import 'estado_chip.dart';

/// Detalle y seguimiento de un pedido. El administrador puede cambiar su estado.
class PedidoDetalleView extends StatefulWidget {
  final String pedidoId;
  final bool esAdmin;

  const PedidoDetalleView({
    super.key,
    required this.pedidoId,
    required this.esAdmin,
  });

  @override
  State<PedidoDetalleView> createState() => _PedidoDetalleViewState();
}

class _PedidoDetalleViewState extends State<PedidoDetalleView> {
  late final PedidoDetalleController _controller;

  @override
  void initState() {
    super.initState();
    _controller = PedidoDetalleController(
      PedidoService(),
      widget.pedidoId,
      esAdmin: widget.esAdmin,
    );
    _controller.cargar();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _avanzar() async {
    final pedido = _controller.pedido;
    if (pedido == null) return;
    final siguiente = siguienteEstado(pedido.estado);
    if (siguiente == null) return;

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cambiar estado'),
        content: Text(
          'Pedido ${numeroPedido(pedido.id)}:\n'
          '"${pedido.estado}" → "$siguiente"',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(minimumSize: const Size(96, 44)),
            child: const Text('Confirmar'),
          ),
        ],
      ),
    );
    if (confirmar != true) return;

    final error = await _controller.avanzarEstado();
    if (!mounted) return;
    final mensajero = ScaffoldMessenger.of(context);
    mensajero.hideCurrentSnackBar();
    mensajero.showSnackBar(
      SnackBar(content: Text(error ?? 'Estado actualizado a "$siguiente"')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Pedido ${numeroPedido(widget.pedidoId)}'),
      ),
      body: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          return switch (_controller.estado) {
            EstadoDetallePedido.cargando =>
              const Center(child: CircularProgressIndicator()),
            EstadoDetallePedido.error => Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Icon(Icons.cloud_off_outlined, size: 64),
                    const SizedBox(height: 16),
                    Text(
                      _controller.mensajeError ?? 'Ocurrió un error.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    FilledButton.icon(
                      onPressed: _controller.cargar,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Reintentar'),
                    ),
                  ],
                ),
              ),
            EstadoDetallePedido.listo => _contenido(context),
          };
        },
      ),
      bottomNavigationBar: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          final pedido = _controller.pedido;
          if (!widget.esAdmin ||
              pedido == null ||
              _controller.estado != EstadoDetallePedido.listo) {
            return const SizedBox.shrink();
          }
          final siguiente = siguienteEstado(pedido.estado);
          if (siguiente == null) return const SizedBox.shrink();

          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: FilledButton.icon(
                onPressed: _controller.ocupado ? null : _avanzar,
                icon: _controller.ocupado
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(iconoEstado(siguiente)),
                label: Text('Marcar como $siguiente'),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _contenido(BuildContext context) {
    final tema = Theme.of(context);
    final pedido = _controller.pedido!;
    final detalles = [...pedido.detalles]..sort((a, b) =>
        (a.productoNombre ?? '').toLowerCase().compareTo(
              (b.productoNombre ?? '').toLowerCase(),
            ));

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  children: [
                    Text(
                      'Estado actual',
                      style: tema.textTheme.titleSmall,
                    ),
                    const Spacer(),
                    EstadoChip(estado: pedido.estado),
                  ],
                ),
                const Divider(height: 24),
                if (widget.esAdmin)
                  _Fila('Consultora', pedido.consultoraNombre ?? '—'),
                _Fila('Recibido el', formatoFechaHora(pedido.enviadoAt)),
                _Fila('Total', formatoBs(pedido.total)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Seguimiento',
          style: tema.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: _LineaTiempo(estadoActual: pedido.estado),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Productos (${detalles.length})',
          style: tema.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Card(
          child: Column(
            children: [
              for (final d in detalles) _FilaProducto(detalle: d),
            ],
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }
}

class _Fila extends StatelessWidget {
  final String etiqueta;
  final String valor;

  const _Fila(this.etiqueta, this.valor);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Text(etiqueta),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              valor,
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilaProducto extends StatelessWidget {
  final DetallePedido detalle;

  const _FilaProducto({required this.detalle});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      title: Text('${detalle.cantidad} × ${detalle.productoNombre ?? 'Producto'}'),
      subtitle: Text(
        '${detalle.productoCodigo ?? ''} · ${formatoBs(detalle.precioUnitario)} c/u',
      ),
      trailing: Text(
        formatoBs(detalle.subtotal),
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _LineaTiempo extends StatelessWidget {
  final String estadoActual;

  const _LineaTiempo({required this.estadoActual});

  @override
  Widget build(BuildContext context) {
    final actual = indiceEstado(estadoActual);
    final pasos = EstadosPedido.todos;

    return Column(
      children: [
        for (var i = 0; i < pasos.length; i++)
          _Paso(
            nombre: pasos[i],
            alcanzado: i <= actual,
            esActual: i == actual,
            esUltimo: i == pasos.length - 1,
            siguienteAlcanzado: i < actual,
          ),
      ],
    );
  }
}

class _Paso extends StatelessWidget {
  final String nombre;
  final bool alcanzado;
  final bool esActual;
  final bool esUltimo;
  final bool siguienteAlcanzado;

  const _Paso({
    required this.nombre,
    required this.alcanzado,
    required this.esActual,
    required this.esUltimo,
    required this.siguienteAlcanzado,
  });

  @override
  Widget build(BuildContext context) {
    final color = alcanzado ? colorEstado(nombre) : Colors.grey.shade400;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Icon(
              alcanzado ? Icons.check_circle : Icons.radio_button_unchecked,
              color: color,
              size: 26,
            ),
            if (!esUltimo)
              Container(
                width: 2,
                height: 26,
                color: siguienteAlcanzado ? color : Colors.grey.shade300,
              ),
          ],
        ),
        const SizedBox(width: 12),
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Text(
            nombre,
            style: TextStyle(
              fontSize: 15,
              fontWeight: esActual ? FontWeight.w800 : FontWeight.w400,
              color: alcanzado ? null : Colors.grey.shade600,
            ),
          ),
        ),
      ],
    );
  }
}
import 'package:flutter/material.dart';

import '../../controllers/consolidacion_controller.dart';
import '../../controllers/notificaciones_controller.dart';
import '../../core/utils/formatters.dart';
import '../../services/catalogo_service.dart';
import '../../services/consolidacion_service.dart';
import 'confirmacion_envio_view.dart';

class ConsolidacionView extends StatefulWidget {
  /// Opcional: para registrar el aviso de confirmación de recepción.
  final NotificacionesController? notificaciones;

  const ConsolidacionView({super.key, this.notificaciones});

  @override
  State<ConsolidacionView> createState() => _ConsolidacionViewState();
}

class _ConsolidacionViewState extends State<ConsolidacionView> {
  late final ConsolidacionController _controller;

  @override
  void initState() {
    super.initState();
    _controller = ConsolidacionController(
      ConsolidacionService(),
      CatalogoService(),
    );
    _controller.cargar();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _confirmarYEnviar() async {
    final c = _controller;
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Enviar pedido a la empresa'),
        content: Text(
          'Se enviará un pedido de ${c.borradores.length} '
          '${c.borradores.length == 1 ? 'cliente' : 'clientes'} con '
          '${c.productos} ${c.productos == 1 ? 'producto' : 'productos'} '
          '(${c.unidades} unidades) por un total de ${formatoBs(c.total)}.\n\n'
          'Después de enviarlo no podrás modificarlo.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(minimumSize: const Size(96, 44)),
            child: const Text('Enviar'),
          ),
        ],
      ),
    );
    if (confirmar != true || !mounted) return;

    final error = await c.enviar();
    if (!mounted) return;

    final pedido = c.resultado;
    if (error == null && pedido != null) {
      widget.notificaciones?.confirmarRecepcion(pedido);
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => ConfirmacionEnvioView(
            pedido: pedido,
            totalPrevio: c.totalPrevio,
          ),
        ),
      );
    } else if (error != null) {
      final mensajero = ScaffoldMessenger.of(context);
      mensajero.hideCurrentSnackBar();
      mensajero.showSnackBar(SnackBar(content: Text(error)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Consolidar pedidos')),
      body: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          return switch (_controller.estado) {
            EstadoConsolidacion.cargando =>
              const Center(child: CircularProgressIndicator()),
            EstadoConsolidacion.error => _mensaje(
                Icons.cloud_off_outlined,
                _controller.mensajeError ?? 'Ocurrió un error.',
                conReintento: true,
              ),
            EstadoConsolidacion.sinCampana => _mensaje(
                Icons.event_busy_outlined,
                'No hay una campaña vigente. No se pueden enviar pedidos.',
              ),
            EstadoConsolidacion.vacio => _mensaje(
                Icons.inbox_outlined,
                'No tienes pedidos pendientes de enviar.\n'
                'Registra productos en el pedido de tus clientes y vuelve aquí.',
                conReintento: true,
              ),
            EstadoConsolidacion.listo => _contenido(context),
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
              label: const Text('Actualizar'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _contenido(BuildContext context) {
    final tema = Theme.of(context);
    final c = _controller;
    final campana = c.campana!;

    return Column(
      children: [
        if (c.enviando) const LinearProgressIndicator(minHeight: 3),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                campana.nombre,
                style: tema.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              Text(
                'Cierra el ${formatoFecha(campana.fechaCierre)}',
                style: tema.textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              Text(
                'Pedidos por cliente',
                style: tema.textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              for (final b in c.borradores)
                Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ExpansionTile(
                    title: Text(b.clienteNombre),
                    subtitle: Text(
                      '${b.unidades} unidades · ${formatoBs(b.total)}',
                    ),
                    children: [
                      for (final d in b.detalles)
                        ListTile(
                          dense: true,
                          title: Text(
                            '${d.cantidad} × ${d.productoNombre ?? 'Producto'}',
                          ),
                          subtitle: Text(d.productoCodigo ?? ''),
                          trailing: Text(formatoBs(d.subtotal)),
                        ),
                    ],
                  ),
                ),
              const SizedBox(height: 12),
              Text(
                'Resumen consolidado de productos',
                style: tema.textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Card(
                child: Column(
                  children: [
                    for (final l in c.lineas)
                      ListTile(
                        dense: true,
                        title: Text(l.nombre),
                        subtitle: Text('${l.codigo} · ${l.cantidad} unidades'),
                        trailing: Text(
                          formatoBs(l.subtotal),
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                  ],
                ),
              ),
            ],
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
                      Text('Total general', style: tema.textTheme.titleMedium),
                      const Spacer(),
                      Text(
                        formatoBs(c.total),
                        style: tema.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: tema.colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    '${c.borradores.length} clientes · ${c.productos} productos · '
                    '${c.unidades} unidades',
                    style: tema.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: c.enviando ? null : _confirmarYEnviar,
                    icon: c.enviando
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.send),
                    label: Text(
                      c.enviando ? 'Enviando...' : 'Enviar pedido a la empresa',
                    ),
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
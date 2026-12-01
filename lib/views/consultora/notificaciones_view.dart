import 'package:flutter/material.dart';

import '../../controllers/notificaciones_controller.dart';
import '../../core/utils/formatters.dart';

class NotificacionesView extends StatefulWidget {
  final NotificacionesController controller;

  const NotificacionesView({super.key, required this.controller});

  @override
  State<NotificacionesView> createState() => _NotificacionesViewState();
}

class _NotificacionesViewState extends State<NotificacionesView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.controller.marcarTodasLeidas();
    });
  }

  IconData _icono(TipoNotificacion tipo) {
    switch (tipo) {
      case TipoNotificacion.recepcion:
        return Icons.check_circle_outline;
      case TipoNotificacion.estado:
        return Icons.local_shipping_outlined;
      case TipoNotificacion.agotado:
        return Icons.warning_amber_outlined;
      case TipoNotificacion.cierre:
        return Icons.event_outlined;
    }
  }

  Color _color(TipoNotificacion tipo) {
    switch (tipo) {
      case TipoNotificacion.recepcion:
        return Colors.green.shade700;
      case TipoNotificacion.estado:
        return Colors.blueGrey;
      case TipoNotificacion.agotado:
        return Colors.deepOrange;
      case TipoNotificacion.cierre:
        return Colors.amber.shade800;
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Notificaciones')),
      body: ListenableBuilder(
        listenable: widget.controller,
        builder: (context, _) {
          final lista = widget.controller.notificaciones;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: tema.colorScheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Recibes avisos mientras la app está abierta: cambios de '
                  'estado, productos agotados y el cierre de campaña.',
                  style: TextStyle(color: tema.colorScheme.onSecondaryContainer),
                ),
              ),
              const SizedBox(height: 12),
              if (lista.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 48),
                  child: Column(
                    children: [
                      Icon(Icons.notifications_none, size: 56),
                      SizedBox(height: 12),
                      Text('Aún no tienes notificaciones.'),
                    ],
                  ),
                )
              else
                for (final n in lista)
                  Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      isThreeLine: true,
                      leading: Icon(_icono(n.tipo), color: _color(n.tipo)),
                      title: Text(
                        n.titulo,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text('${n.cuerpo}\n${formatoFechaHora(n.hora)}'),
                    ),
                  ),
            ],
          );
        },
      ),
    );
  }
}
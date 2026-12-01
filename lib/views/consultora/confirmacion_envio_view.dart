import 'package:flutter/material.dart';

import '../../core/utils/formatters.dart';
import '../../models/pedido.dart';

class ConfirmacionEnvioView extends StatelessWidget {
  final Pedido pedido;
  final double totalPrevio;

  const ConfirmacionEnvioView({
    super.key,
    required this.pedido,
    required this.totalPrevio,
  });

  void _volver(BuildContext context) {
    Navigator.of(context).popUntil((ruta) => ruta.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final recalculado = (pedido.total - totalPrevio).abs() > 0.005;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (volvio, _) {
        if (!volvio) _volver(context);
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Pedido enviado'),
          automaticallyImplyLeading: false,
        ),
        body: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Icon(Icons.check_circle, size: 88, color: Colors.green.shade600),
            const SizedBox(height: 12),
            Text(
              'Pedido enviado correctamente',
              textAlign: TextAlign.center,
              style: tema.textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            const Text(
              'La empresa recibió tu pedido.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _Fila(
                      'N.º de pedido',
                      pedido.id.substring(0, 8).toUpperCase(),
                    ),
                    _Fila('Enviado el', formatoFechaHora(pedido.enviadoAt)),
                    _Fila('Total', formatoBs(pedido.total)),
                    _Fila('Estado', pedido.estado),
                  ],
                ),
              ),
            ),
            if (recalculado) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: tema.colorScheme.tertiaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'El total final (${formatoBs(pedido.total)}) se recalculó con '
                  'los precios vigentes al enviar; en pantalla se mostraba '
                  '${formatoBs(totalPrevio)}.',
                  style: TextStyle(color: tema.colorScheme.onTertiaryContainer),
                ),
              ),
            ],
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: () => _volver(context),
              icon: const Icon(Icons.home_outlined),
              label: const Text('Volver al panel'),
            ),
          ],
        ),
      ),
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
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Text(etiqueta),
          const Spacer(),
          Text(valor, style: const TextStyle(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}
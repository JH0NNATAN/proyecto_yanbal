import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';

Color colorEstado(String estado) {
  switch (estado) {
    case EstadosPedido.recibido:
      return Colors.blueGrey;
    case EstadosPedido.verificado:
      return Colors.amber.shade800;
    case EstadosPedido.enPreparacion:
      return Colors.deepOrange;
    case EstadosPedido.despachado:
      return Colors.green.shade700;
    default:
      return Colors.grey;
  }
}

IconData iconoEstado(String estado) {
  switch (estado) {
    case EstadosPedido.recibido:
      return Icons.inbox_outlined;
    case EstadosPedido.verificado:
      return Icons.fact_check_outlined;
    case EstadosPedido.enPreparacion:
      return Icons.inventory_2_outlined;
    case EstadosPedido.despachado:
      return Icons.local_shipping_outlined;
    default:
      return Icons.help_outline;
  }
}

class EstadoChip extends StatelessWidget {
  final String estado;

  const EstadoChip({super.key, required this.estado});

  @override
  Widget build(BuildContext context) {
    final color = colorEstado(estado);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        estado,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      ),
    );
  }
}
import 'package:flutter/material.dart';

import '../../controllers/pedido_cliente_controller.dart';
import '../../core/utils/formatters.dart';
import '../../models/producto.dart';
import '../shared/producto_imagen.dart';
import 'agregar_al_pedido_bar.dart';

class ProductoDetalleView extends StatelessWidget {
  final Producto producto;
  final String? imagenUrl;

  /// Si se indica, se muestra el selector para agregar al pedido de un cliente.
  final PedidoClienteController? pedido;

  const ProductoDetalleView({
    super.key,
    required this.producto,
    required this.imagenUrl,
    this.pedido,
  });

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final conPromo =
        producto.enPromocion && producto.precioPromocion != null;
    final stock = producto.stock;

    String disponibilidad;
    IconData iconoDisponibilidad;
    Color colorDisponibilidad;
    if (producto.agotado) {
      disponibilidad = 'Agotado';
      iconoDisponibilidad = Icons.block;
      colorDisponibilidad = tema.colorScheme.error;
    } else if (stock != null && stock <= 5) {
      disponibilidad = 'Últimas $stock unidades';
      iconoDisponibilidad = Icons.warning_amber_outlined;
      colorDisponibilidad = Colors.orange.shade800;
    } else {
      disponibilidad = 'Disponible';
      iconoDisponibilidad = Icons.check_circle_outline;
      colorDisponibilidad = Colors.green.shade700;
    }

    return Scaffold(
      appBar: AppBar(title: Text(producto.codigo)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          AspectRatio(
            aspectRatio: 1.3,
            child: ProductoImagen(url: imagenUrl, radio: 16),
          ),
          const SizedBox(height: 16),
          Text(
            producto.nombre,
            style: tema.textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text('${producto.categoria} · Código ${producto.codigo}'),
          const SizedBox(height: 16),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            children: [
              Text(
                formatoBs(producto.precioVigente),
                style: tema.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: tema.colorScheme.primary,
                ),
              ),
              if (conPromo)
                Text(
                  formatoBs(producto.precio),
                  style: tema.textTheme.titleMedium?.copyWith(
                    decoration: TextDecoration.lineThrough,
                  ),
                ),
              if (conPromo)
                Chip(
                  label: const Text('Promoción'),
                  visualDensity: VisualDensity.compact,
                  backgroundColor: tema.colorScheme.tertiaryContainer,
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(iconoDisponibilidad, color: colorDisponibilidad),
              const SizedBox(width: 8),
              Text(
                disponibilidad,
                style: TextStyle(
                  color: colorDisponibilidad,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
                    if (pedido != null) ...[
            const SizedBox(height: 16),
            if (producto.agotado)
              const Text('Este producto está agotado y no se puede agregar.')
            else
              AgregarAlPedidoBar(producto: producto, pedido: pedido!),
          ],
          if (producto.descripcion != null &&
              producto.descripcion!.isNotEmpty) ...[
            const SizedBox(height: 20),
            Text(
              'Descripción',
              style: tema.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
            Text(producto.descripcion!),
          ],
        ],
      ),
    );
  }
}
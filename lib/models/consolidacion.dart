import 'pedido_cliente.dart';

/// Pedido en borrador de un cliente, listo para consolidar.
class BorradorConsolidable {
  final String pedidoClienteId;
  final String clienteNombre;
  final List<DetallePedidoCliente> detalles;

  const BorradorConsolidable({
    required this.pedidoClienteId,
    required this.clienteNombre,
    required this.detalles,
  });

  double get total => detalles.fold(0.0, (suma, d) => suma + d.subtotal);
  int get unidades => detalles.fold(0, (suma, d) => suma + d.cantidad);

  factory BorradorConsolidable.fromJson(Map<String, dynamic> json) {
    final cliente = json['clientes'] as Map<String, dynamic>?;
    final lista = (json['detalle_pedido_cliente'] as List<dynamic>? ?? [])
        .map((d) => DetallePedidoCliente.fromJson(d as Map<String, dynamic>))
        .toList();
    lista.sort((a, b) => (a.productoNombre ?? '')
        .toLowerCase()
        .compareTo((b.productoNombre ?? '').toLowerCase()));

    return BorradorConsolidable(
      pedidoClienteId: json['id'] as String,
      clienteNombre: (cliente?['nombre_completo'] as String?) ?? 'Cliente',
      detalles: lista,
    );
  }
}

/// Total de un producto sumando los pedidos de todos los clientes.
class LineaConsolidada {
  final String productoId;
  final String codigo;
  final String nombre;
  final int cantidad;
  final double subtotal;

  const LineaConsolidada({
    required this.productoId,
    required this.codigo,
    required this.nombre,
    required this.cantidad,
    required this.subtotal,
  });

  static List<LineaConsolidada> consolidar(List<BorradorConsolidable> borradores) {
    final acumulado = <String, LineaConsolidada>{};
    for (final borrador in borradores) {
      for (final d in borrador.detalles) {
        final previa = acumulado[d.productoId];
        acumulado[d.productoId] = LineaConsolidada(
          productoId: d.productoId,
          codigo: d.productoCodigo ?? '',
          nombre: d.productoNombre ?? 'Producto',
          cantidad: (previa?.cantidad ?? 0) + d.cantidad,
          subtotal: (previa?.subtotal ?? 0) + d.subtotal,
        );
      }
    }
    final lineas = acumulado.values.toList();
    lineas.sort((a, b) => a.nombre.toLowerCase().compareTo(b.nombre.toLowerCase()));
    return lineas;
  }
}
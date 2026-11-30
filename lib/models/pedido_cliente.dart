import '../core/utils/json_utils.dart';

/// Pedido individual de un cliente (borrador hasta consolidar y enviar).
class PedidoCliente {
  final String id;
  final String consultoraId;
  final String clienteId;
  final String campanaId;
  final String estado; // 'borrador' | 'consolidado'
  final String? pedidoId;

  const PedidoCliente({
    required this.id,
    required this.consultoraId,
    required this.clienteId,
    required this.campanaId,
    required this.estado,
    this.pedidoId,
  });

  bool get esBorrador => estado == 'borrador';

  factory PedidoCliente.fromJson(Map<String, dynamic> json) => PedidoCliente(
        id: json['id'] as String,
        consultoraId: json['consultora_id'] as String,
        clienteId: json['cliente_id'] as String,
        campanaId: json['campana_id'] as String,
        estado: json['estado'] as String,
        pedidoId: json['pedido_id'] as String?,
      );
}

class DetallePedidoCliente {
  final String id;
  final String pedidoClienteId;
  final String productoId;
  final int cantidad;
  final double precioUnitario;
  final double subtotal;
  final String? productoCodigo;
  final String? productoNombre;

  const DetallePedidoCliente({
    required this.id,
    required this.pedidoClienteId,
    required this.productoId,
    required this.cantidad,
    required this.precioUnitario,
    required this.subtotal,
    this.productoCodigo,
    this.productoNombre,
  });

  factory DetallePedidoCliente.fromJson(Map<String, dynamic> json) {
    final producto = json['productos'] as Map<String, dynamic>?;
    return DetallePedidoCliente(
      id: json['id'] as String,
      pedidoClienteId: json['pedido_cliente_id'] as String,
      productoId: json['producto_id'] as String,
      cantidad: json['cantidad'] as int,
      precioUnitario: toDouble(json['precio_unitario']),
      subtotal: toDouble(json['subtotal']),
      productoCodigo: producto?['codigo'] as String?,
      productoNombre: producto?['nombre'] as String?,
    );
  }
}
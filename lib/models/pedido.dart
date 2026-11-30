import '../core/utils/json_utils.dart';

/// Pedido general enviado a la empresa.
class Pedido {
  final String id;
  final String consultoraId;
  final String campanaId;
  final String estado;
  final double total;
  final DateTime enviadoAt;
  final String? consultoraNombre; // viene de un join con perfiles (opcional)
  final List<DetallePedido> detalles; // viene de un join (opcional)

  const Pedido({
    required this.id,
    required this.consultoraId,
    required this.campanaId,
    required this.estado,
    required this.total,
    required this.enviadoAt,
    this.consultoraNombre,
    this.detalles = const [],
  });

  factory Pedido.fromJson(Map<String, dynamic> json) {
    final perfil = json['perfiles'] as Map<String, dynamic>?;
    final detalles = json['detalle_pedido'] as List<dynamic>?;
    return Pedido(
      id: json['id'] as String,
      consultoraId: json['consultora_id'] as String,
      campanaId: json['campana_id'] as String,
      estado: json['estado'] as String,
      total: toDouble(json['total']),
      enviadoAt: DateTime.parse(json['enviado_at'] as String).toLocal(),
      consultoraNombre: perfil?['nombre_completo'] as String?,
      detalles: detalles
              ?.map((d) => DetallePedido.fromJson(d as Map<String, dynamic>))
              .toList() ??
          const [],
    );
  }
}

class DetallePedido {
  final String id;
  final String pedidoId;
  final String productoId;
  final int cantidad;
  final double precioUnitario;
  final double subtotal;
  final String? productoCodigo; // join con productos (opcional)
  final String? productoNombre;

  const DetallePedido({
    required this.id,
    required this.pedidoId,
    required this.productoId,
    required this.cantidad,
    required this.precioUnitario,
    required this.subtotal,
    this.productoCodigo,
    this.productoNombre,
  });

  factory DetallePedido.fromJson(Map<String, dynamic> json) {
    final producto = json['productos'] as Map<String, dynamic>?;
    return DetallePedido(
      id: json['id'] as String,
      pedidoId: json['pedido_id'] as String,
      productoId: json['producto_id'] as String,
      cantidad: json['cantidad'] as int,
      precioUnitario: toDouble(json['precio_unitario']),
      subtotal: toDouble(json['subtotal']),
      productoCodigo: producto?['codigo'] as String?,
      productoNombre: producto?['nombre'] as String?,
    );
  }
}
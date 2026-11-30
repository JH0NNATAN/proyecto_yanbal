import 'package:flutter_test/flutter_test.dart';
import 'package:yanbal_pedidos/models/pedido.dart';
import 'package:yanbal_pedidos/models/producto.dart';

Map<String, dynamic> _productoJson({
  bool enPromocion = false,
  dynamic precioPromocion,
  int? stock = 10,
  bool disponible = true,
}) =>
    {
      'id': 'p1',
      'campana_id': 'c1',
      'codigo': 'DEMO-001',
      'nombre': 'Producto demo',
      'descripcion': null,
      'categoria': 'Maquillaje',
      'precio': 100,
      'en_promocion': enPromocion,
      'precio_promocion': precioPromocion,
      'stock': stock,
      'disponible': disponible,
      'imagen_path': null,
    };

void main() {
  test('Producto usa el precio de promoción cuando corresponde', () {
    final p = Producto.fromJson(
      _productoJson(enPromocion: true, precioPromocion: 80.5),
    );
    expect(p.precioVigente, 80.5);
  });

  test('Producto con stock 0 o no disponible figura como agotado', () {
    expect(Producto.fromJson(_productoJson(stock: 0)).agotado, isTrue);
    expect(Producto.fromJson(_productoJson(disponible: false)).agotado, isTrue);
    expect(Producto.fromJson(_productoJson(stock: null)).agotado, isFalse);
  });

  test('Pedido.fromJson lee consultora y detalles anidados', () {
    final pedido = Pedido.fromJson({
      'id': 'ped1',
      'consultora_id': 'u1',
      'campana_id': 'c1',
      'estado': 'Recibido',
      'total': 96,
      'enviado_at': '2026-11-30T15:00:00+00:00',
      'perfiles': {'nombre_completo': 'Consultora DEMO'},
      'detalle_pedido': [
        {
          'id': 'd1',
          'pedido_id': 'ped1',
          'producto_id': 'p1',
          'cantidad': 2,
          'precio_unitario': 48,
          'subtotal': 96,
          'productos': {'codigo': 'DEMO-002', 'nombre': 'Limpiador facial en gel'},
        }
      ],
    });

    expect(pedido.consultoraNombre, 'Consultora DEMO');
    expect(pedido.detalles.length, 1);
    expect(pedido.detalles.first.productoCodigo, 'DEMO-002');
    expect(pedido.detalles.first.subtotal, 96.0);
  });
}
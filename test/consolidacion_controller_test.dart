import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:yanbal_pedidos/controllers/consolidacion_controller.dart';
import 'package:yanbal_pedidos/models/campana.dart';
import 'package:yanbal_pedidos/models/consolidacion.dart';
import 'package:yanbal_pedidos/models/pedido.dart';
import 'package:yanbal_pedidos/models/pedido_cliente.dart';
import 'package:yanbal_pedidos/services/catalogo_service.dart';
import 'package:yanbal_pedidos/services/consolidacion_service.dart';

class _FakeCatalogo extends CatalogoService {
  final Campana? campana;
  _FakeCatalogo(this.campana);

  @override
  Future<Campana?> campanaVigente() async => campana;
}

class _FakeConsolidacion extends ConsolidacionService {
  List<BorradorConsolidable> datos;
  Completer<void>? espera;
  PostgrestException? errorAlEnviar;
  int envios = 0;

  _FakeConsolidacion(this.datos);

  @override
  Future<List<BorradorConsolidable>> borradores(String campanaId) async => datos;

  @override
  Future<String> enviar(String campanaId) async {
    envios++;
    if (espera != null) await espera!.future;
    if (errorAlEnviar != null) throw errorAlEnviar!;
    return 'ped-1';
  }

  @override
  Future<Pedido> pedido(String id) async => Pedido(
        id: id,
        consultoraId: 'u1',
        campanaId: 'c1',
        estado: 'Recibido',
        total: 70,
        enviadoAt: DateTime(2026, 11, 30, 15, 0),
      );
}

final _campana = Campana(
  id: 'c1',
  nombre: 'DEMO Campaña',
  fechaInicio: DateTime(2026, 11, 23),
  fechaCierre: DateTime(2026, 12, 14),
  vigente: true,
);

DetallePedidoCliente _d(String id, String productoId, int cantidad, double precio) =>
    DetallePedidoCliente(
      id: id,
      pedidoClienteId: 'pc',
      productoId: productoId,
      cantidad: cantidad,
      precioUnitario: precio,
      subtotal: cantidad * precio,
      productoCodigo: 'COD-$productoId',
      productoNombre: 'Producto $productoId',
    );

BorradorConsolidable _b(String id, String cliente, List<DetallePedidoCliente> det) =>
    BorradorConsolidable(pedidoClienteId: id, clienteNombre: cliente, detalles: det);

List<BorradorConsolidable> _datos() => [
      _b('pc1', 'Ana', [_d('d1', '1', 2, 10), _d('d2', '2', 1, 20)]),
      _b('pc2', 'Luis', [_d('d3', '1', 3, 10)]),
    ];

Future<(ConsolidacionController, _FakeConsolidacion)> _abrir({
  List<BorradorConsolidable>? datos,
  Campana? campana,
}) async {
  final servicio = _FakeConsolidacion(datos ?? _datos());
  final c = ConsolidacionController(servicio, _FakeCatalogo(campana ?? _campana));
  await c.cargar();
  return (c, servicio);
}

void main() {
  test('consolida los productos de todos los clientes y calcula totales', () async {
    final (c, _) = await _abrir();

    expect(c.estado, EstadoConsolidacion.listo);
    expect(c.borradores.length, 2);
    expect(c.productos, 2);
    expect(c.unidades, 6);
    expect(c.total, 70.0);

    final producto1 = c.lineas.firstWhere((l) => l.productoId == '1');
    expect(producto1.cantidad, 5);
    expect(producto1.subtotal, 50.0);
  });

  test('sin pedidos con productos queda en estado vacío', () async {
    final (c, _) = await _abrir(datos: [_b('pc1', 'Ana', [])]);
    expect(c.estado, EstadoConsolidacion.vacio);
    expect(await c.enviar(), 'No hay productos para enviar.');
  });

  test('sin campaña vigente no permite enviar', () async {
    final servicio = _FakeConsolidacion(_datos());
    final c = ConsolidacionController(servicio, _FakeCatalogo(null));
    await c.cargar();

    expect(c.estado, EstadoConsolidacion.sinCampana);
    expect(await c.enviar(), 'No hay productos para enviar.');
    expect(servicio.envios, 0);
  });

  test('enviar correctamente guarda el resultado y bloquea un segundo envío',
      () async {
    final (c, servicio) = await _abrir();

    expect(await c.enviar(), isNull);
    expect(c.resultado?.estado, 'Recibido');
    expect(c.totalPrevio, 70.0);

    expect(await c.enviar(), 'Este pedido ya fue enviado.');
    expect(servicio.envios, 1);
  });

  test('ignora pulsaciones repetidas mientras se envía', () async {
    final (c, servicio) = await _abrir();
    servicio.espera = Completer<void>();

    final primero = c.enviar();
    final segundo = await c.enviar();
    expect(segundo, 'Ya se está enviando el pedido, espera un momento.');

    servicio.espera!.complete();
    expect(await primero, isNull);
    expect(servicio.envios, 1);
  });

  test('muestra el mensaje del servidor si rechaza el envío', () async {
    final (c, servicio) = await _abrir();
    servicio.errorAlEnviar = const PostgrestException(
      message: 'La campaña no está vigente o ya cerró',
      code: 'P0001',
    );

    final error = await c.enviar();
    expect(error, 'La campaña no está vigente o ya cerró');
    expect(c.resultado, isNull);
    expect(c.enviando, isFalse);
  });
}
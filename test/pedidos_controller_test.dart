import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:yanbal_pedidos/controllers/pedido_detalle_controller.dart';
import 'package:yanbal_pedidos/controllers/pedidos_controller.dart';
import 'package:yanbal_pedidos/core/utils/estado_pedido.dart';
import 'package:yanbal_pedidos/models/pedido.dart';
import 'package:yanbal_pedidos/services/pedido_service.dart';

class _FakePedidoService extends PedidoService {
  List<Pedido> datos;
  bool falla = false;
  PostgrestException? errorAlCambiar;

  _FakePedidoService(this.datos);

  @override
  Future<List<Pedido>> listar() async {
    if (falla) throw Exception('sin red');
    return List.of(datos);
  }

  @override
  Future<Pedido> detalle(String id) async =>
      datos.firstWhere((p) => p.id == id);

  @override
  Future<Pedido> cambiarEstado(String id, String estado) async {
    if (errorAlCambiar != null) throw errorAlCambiar!;
    final i = datos.indexWhere((p) => p.id == id);
    datos[i] = _pedido(id, estado);
    return datos[i];
  }
}

Pedido _pedido(String id, String estado) => Pedido(
      id: id,
      consultoraId: 'u1',
      campanaId: 'c1',
      estado: estado,
      total: 50,
      enviadoAt: DateTime(2026, 11, 30, 15, 0),
      consultoraNombre: 'Consultora DEMO',
    );

void main() {
  test('siguienteEstado sigue el orden y termina en Despachado', () {
    expect(siguienteEstado('Recibido'), 'Verificado');
    expect(siguienteEstado('Verificado'), 'En Preparación');
    expect(siguienteEstado('En Preparación'), 'Despachado');
    expect(siguienteEstado('Despachado'), isNull);
  });

  group('PedidosController', () {
    test('carga, cuenta por estado y filtra', () async {
      final c = PedidosController(_FakePedidoService([
        _pedido('a', 'Recibido'),
        _pedido('b', 'Recibido'),
        _pedido('c', 'Despachado'),
      ]));
      await c.cargar();

      expect(c.estado, EstadoListaPedidos.listo);
      expect(c.contar(null), 3);
      expect(c.contar('Recibido'), 2);
      expect(c.contar('Verificado'), 0);

      c.filtrar('Despachado');
      expect(c.pedidos.map((p) => p.id), ['c']);
      c.filtrar(null);
      expect(c.pedidos.length, 3);
    });

    test('sin pedidos queda en estado vacío', () async {
      final c = PedidosController(_FakePedidoService([]));
      await c.cargar();
      expect(c.estado, EstadoListaPedidos.vacio);
    });

    test('un fallo de red deja el estado de error', () async {
      final servicio = _FakePedidoService([])..falla = true;
      final c = PedidosController(servicio);
      await c.cargar();
      expect(c.estado, EstadoListaPedidos.error);
      expect(c.mensajeError, isNotNull);
    });
  });

  group('PedidoDetalleController', () {
    test('el administrador avanza paso a paso hasta Despachado', () async {
      final servicio = _FakePedidoService([_pedido('a', 'Recibido')]);
      final c = PedidoDetalleController(servicio, 'a', esAdmin: true);
      await c.cargar();

      expect(await c.avanzarEstado(), isNull);
      expect(c.pedido!.estado, 'Verificado');
      expect(await c.avanzarEstado(), isNull);
      expect(c.pedido!.estado, 'En Preparación');
      expect(await c.avanzarEstado(), isNull);
      expect(c.pedido!.estado, 'Despachado');

      expect(await c.avanzarEstado(), 'El pedido ya fue despachado.');
    });

    test('la consultora no puede cambiar el estado', () async {
      final servicio = _FakePedidoService([_pedido('a', 'Recibido')]);
      final c = PedidoDetalleController(servicio, 'a', esAdmin: false);
      await c.cargar();

      expect(await c.avanzarEstado(),
          'Solo el personal administrativo puede cambiar el estado.');
      expect(c.pedido!.estado, 'Recibido');
    });

    test('muestra el mensaje del servidor si rechaza la transición', () async {
      final servicio = _FakePedidoService([_pedido('a', 'Recibido')])
        ..errorAlCambiar = const PostgrestException(
          message: 'Cambio de estado no permitido: Recibido → Despachado',
          code: 'P0001',
        );
      final c = PedidoDetalleController(servicio, 'a', esAdmin: true);
      await c.cargar();

      expect(await c.avanzarEstado(),
          'Cambio de estado no permitido: Recibido → Despachado');
      expect(c.pedido!.estado, 'Recibido');
    });

    test('sin filas afectadas informa falta de permiso', () async {
      final servicio = _FakePedidoService([_pedido('a', 'Recibido')])
        ..errorAlCambiar =
            const PostgrestException(message: '0 rows', code: 'PGRST116');
      final c = PedidoDetalleController(servicio, 'a', esAdmin: true);
      await c.cargar();

      expect(await c.avanzarEstado(),
          'No tienes permiso para realizar esta operación.');
    });
  });
}
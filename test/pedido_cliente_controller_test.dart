import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:yanbal_pedidos/controllers/pedido_cliente_controller.dart';
import 'package:yanbal_pedidos/core/utils/validators.dart';
import 'package:yanbal_pedidos/models/campana.dart';
import 'package:yanbal_pedidos/models/cliente.dart';
import 'package:yanbal_pedidos/models/pedido_cliente.dart';
import 'package:yanbal_pedidos/models/producto.dart';
import 'package:yanbal_pedidos/services/catalogo_service.dart';
import 'package:yanbal_pedidos/services/pedido_cliente_service.dart';

class _FakeCatalogo extends CatalogoService {
  final Campana? campana;
  _FakeCatalogo(this.campana);

  @override
  Future<Campana?> campanaVigente() async => campana;
}

/// Simula al servidor: fija el precio en 10 y calcula el subtotal.
class _FakePedidoService extends PedidoClienteService {
  PedidoCliente? borrador;
  final List<DetallePedidoCliente> filas = [];
  int borradoresCreados = 0;
  PostgrestException? errorAlAgregar;

  @override
  Future<PedidoCliente?> borradorDe(String clienteId, String campanaId) async =>
      borrador;

  @override
  Future<PedidoCliente> crearBorrador(String clienteId, String campanaId) async {
    borradoresCreados++;
    borrador = PedidoCliente(
      id: 'pc1',
      consultoraId: 'u1',
      clienteId: clienteId,
      campanaId: campanaId,
      estado: 'borrador',
    );
    return borrador!;
  }

  @override
  Future<List<DetallePedidoCliente>> detalles(String pedidoClienteId) async =>
      List.of(filas);

  @override
  Future<DetallePedidoCliente> agregarDetalle(
    String pedidoClienteId,
    String productoId,
    int cantidad,
  ) async {
    if (errorAlAgregar != null) throw errorAlAgregar!;
    final fila = _fila('d${filas.length + 1}', productoId, cantidad);
    filas.add(fila);
    return fila;
  }

  @override
  Future<DetallePedidoCliente> actualizarCantidad(
    String detalleId,
    int cantidad,
  ) async {
    final i = filas.indexWhere((f) => f.id == detalleId);
    filas[i] = _fila(detalleId, filas[i].productoId, cantidad);
    return filas[i];
  }

  @override
  Future<void> eliminarDetalle(String detalleId) async {
    filas.removeWhere((f) => f.id == detalleId);
  }

  @override
  Future<void> eliminarBorrador(String pedidoClienteId) async {
    borrador = null;
    filas.clear();
  }

  DetallePedidoCliente _fila(String id, String productoId, int cantidad) =>
      DetallePedidoCliente(
        id: id,
        pedidoClienteId: 'pc1',
        productoId: productoId,
        cantidad: cantidad,
        precioUnitario: 10,
        subtotal: 10.0 * cantidad,
        productoCodigo: 'COD-$productoId',
        productoNombre: 'Producto $productoId',
      );
}

Producto _producto(String id, {int? stock = 20, bool disponible = true}) =>
    Producto(
      id: id,
      campanaId: 'c1',
      codigo: 'COD-$id',
      nombre: 'Producto $id',
      categoria: 'Maquillaje',
      precio: 10,
      enPromocion: false,
      stock: stock,
      disponible: disponible,
    );

final _campana = Campana(
  id: 'c1',
  nombre: 'DEMO Campaña',
  fechaInicio: DateTime(2026, 11, 23),
  fechaCierre: DateTime(2026, 12, 14),
  vigente: true,
);

const _cliente = Cliente(
  id: 'cl1',
  consultoraId: 'u1',
  nombreCompleto: 'Ana Pérez',
  telefono: '71111111',
);

Future<(PedidoClienteController, _FakePedidoService)> _abrir({
  Campana? campana,
}) async {
  final servicio = _FakePedidoService();
  final c = PedidoClienteController(
    servicio,
    _FakeCatalogo(campana ?? _campana),
    _cliente,
  );
  await c.cargar();
  return (c, servicio);
}

void main() {
  test('Validators.cantidad valida entero positivo y máximo', () {
    expect(Validators.cantidad('', maximo: 5), 'Ingresa la cantidad');
    expect(Validators.cantidad('abc', maximo: 5), 'Ingresa un número entero');
    expect(Validators.cantidad('0', maximo: 5), 'La cantidad debe ser mayor a 0');
    expect(Validators.cantidad('6', maximo: 5), 'Máximo permitido: 5');
    expect(Validators.cantidad('3', maximo: 5), isNull);
  });

  test('abrir sin borrador muestra pedido vacío y no crea nada', () async {
    final (c, servicio) = await _abrir();

    expect(c.estado, EstadoPedidoCliente.listo);
    expect(c.detalles, isEmpty);
    expect(c.total, 0);
    expect(servicio.borradoresCreados, 0);
  });

  test('sin campaña vigente no permite pedidos', () async {
    final servicio = _FakePedidoService();
    final c = PedidoClienteController(servicio, _FakeCatalogo(null), _cliente);
    await c.cargar();

    expect(c.estado, EstadoPedidoCliente.sinCampana);
  });

  test('agregar crea el borrador una sola vez y calcula el total', () async {
    final (c, servicio) = await _abrir();

    expect(await c.agregar(_producto('1'), 2), isNull);
    expect(await c.agregar(_producto('2'), 3), isNull);

    expect(servicio.borradoresCreados, 1);
    expect(c.detalles.length, 2);
    expect(c.unidades, 5);
    expect(c.total, 50.0);
  });

  test('agregar el mismo producto suma la cantidad en la misma fila', () async {
    final (c, _) = await _abrir();

    await c.agregar(_producto('1'), 2);
    await c.agregar(_producto('1'), 3);

    expect(c.detalles.length, 1);
    expect(c.cantidadDe('1'), 5);
    expect(c.total, 50.0);
  });

  test('rechaza cantidad inválida, agotado y exceso de stock', () async {
    final (c, servicio) = await _abrir();

    expect(await c.agregar(_producto('1'), 0), 'La cantidad debe ser mayor a 0.');
    expect(await c.agregar(_producto('2', disponible: false), 1),
        'El producto está agotado.');
    expect(await c.agregar(_producto('3', stock: 5), 6),
        'Solo hay 5 unidades disponibles.');

    await c.agregar(_producto('3', stock: 5), 3);
    expect(await c.agregar(_producto('3', stock: 5), 3),
        'Solo hay 5 unidades disponibles (ya tienes 3 en el pedido).');

    expect(c.cantidadDe('3'), 3);
    expect(servicio.borradoresCreados, 1);
  });

  test('muestra el mensaje de las reglas del servidor', () async {
    final (c, servicio) = await _abrir();
    servicio.errorAlAgregar = const PostgrestException(
      message: 'Stock insuficiente para COD-1 (disponible: 5)',
      code: 'P0001',
    );

    final error = await c.agregar(_producto('1'), 1);
    expect(error, 'Stock insuficiente para COD-1 (disponible: 5)');
    expect(c.detalles, isEmpty);
  });

  test('cambiar cantidad, quitar y vaciar actualizan el pedido', () async {
    final (c, servicio) = await _abrir();
    await c.agregar(_producto('1'), 2);
    await c.agregar(_producto('2'), 1);

    expect(await c.cambiarCantidad(c.detalles.first, 4), isNull);
    expect(c.total, 50.0);

    expect(await c.cambiarCantidad(c.detalles.first, 0),
        'La cantidad mínima es 1.');

    expect(await c.quitar(c.detalles.first), isNull);
    expect(c.detalles.length, 1);

    expect(await c.vaciar(), isNull);
    expect(c.detalles, isEmpty);
    expect(c.pedido, isNull);
    expect(servicio.borrador, isNull);
  });
}
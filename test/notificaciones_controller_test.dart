import 'package:flutter_test/flutter_test.dart';
import 'package:yanbal_pedidos/controllers/notificaciones_controller.dart';
import 'package:yanbal_pedidos/models/campana.dart';
import 'package:yanbal_pedidos/models/pedido.dart';
import 'package:yanbal_pedidos/services/catalogo_service.dart';
import 'package:yanbal_pedidos/services/notificacion_service.dart';
import 'package:yanbal_pedidos/services/seguimiento_service.dart';

class _FakeAvisos extends NotificacionService {
  final List<String> mostrados = [];

  @override
  Future<void> inicializar() async {}

  @override
  Future<void> mostrar({required String titulo, required String cuerpo}) async {
    mostrados.add('$titulo | $cuerpo');
  }
}

class _FakeSeguimiento extends SeguimientoService {
  final Map<String, String> estados;
  bool enBorradores = true;

  _FakeSeguimiento([Map<String, String>? estados]) : estados = estados ?? {};

  @override
  Future<Map<String, String>> estadosActuales() async => estados;

  @override
  Future<bool> productoEnBorradores(String productoId) async => enBorradores;

  @override
  void suscribir({
    required String consultoraId,
    required void Function(Map<String, dynamic>) alCambiarPedido,
    required void Function(Map<String, dynamic>) alCambiarProducto,
  }) {}

  @override
  Future<void> cancelar() async {}
}

class _FakeCatalogo extends CatalogoService {
  final Campana? campana;
  _FakeCatalogo(this.campana);

  @override
  Future<Campana?> campanaVigente() async => campana;
}

final _campana = Campana(
  id: 'c1',
  nombre: 'DEMO Campaña',
  fechaInicio: DateTime(2026, 11, 23),
  fechaCierre: DateTime(2026, 12, 14),
  vigente: true,
);

Future<NotificacionesController> _iniciar(
  _FakeSeguimiento seguimiento,
  _FakeAvisos avisos, {
  DateTime? hoy,
}) async {
  final c = NotificacionesController(
    seguimiento,
    _FakeCatalogo(_campana),
    avisos,
    ahora: () => hoy ?? DateTime(2026, 12, 1, 9),
  );
  await c.iniciar('u1');
  return c;
}

void main() {
  test('diasParaCierre cuenta los días hasta la fecha de cierre', () {
    expect(diasParaCierre(_campana, DateTime(2026, 12, 14, 8)), 0);
    expect(diasParaCierre(_campana, DateTime(2026, 12, 12, 23)), 2);
    expect(diasParaCierre(_campana, DateTime(2026, 12, 15)), -1);
  });

  test('avisa el cambio de estado y no repite si el estado no cambió', () async {
    final avisos = _FakeAvisos();
    final c = await _iniciar(_FakeSeguimiento({'abcd1234-x': 'Recibido'}), avisos);

    await c.procesarCambioPedido({'id': 'abcd1234-x', 'estado': 'Recibido'});
    expect(avisos.mostrados, isEmpty);

    await c.procesarCambioPedido({'id': 'abcd1234-x', 'estado': 'Verificado'});
    expect(avisos.mostrados.length, 1);
    expect(avisos.mostrados.first, contains('"Recibido" → "Verificado"'));
    expect(c.noLeidas, 1);

    c.marcarTodasLeidas();
    expect(c.noLeidas, 0);
  });

  test('un pedido desconocido: Recibido no avisa, otro estado sí', () async {
    final avisos = _FakeAvisos();
    final c = await _iniciar(_FakeSeguimiento(), avisos);

    await c.procesarCambioPedido({'id': 'nuevo-0001', 'estado': 'Recibido'});
    expect(avisos.mostrados, isEmpty);

    await c.procesarCambioPedido({'id': 'otro-00002', 'estado': 'En Preparación'});
    expect(avisos.mostrados.length, 1);
    expect(avisos.mostrados.first, contains('ahora está "En Preparación"'));
  });

  test('avisa un producto agotado solo si está en un pedido sin enviar', () async {
    final avisos = _FakeAvisos();
    final seguimiento = _FakeSeguimiento();
    final c = await _iniciar(seguimiento, avisos);

    final agotado = {
      'id': 'p1',
      'nombre': 'Labial mate',
      'codigo': 'DEMO-004',
      'disponible': false,
      'stock': 10,
    };

    seguimiento.enBorradores = false;
    await c.procesarCambioProducto(agotado);
    expect(avisos.mostrados, isEmpty);

    seguimiento.enBorradores = true;
    await c.procesarCambioProducto(agotado);
    expect(avisos.mostrados.length, 1);
    expect(avisos.mostrados.first, contains('Labial mate'));

    // No repite mientras siga agotado.
    await c.procesarCambioProducto(agotado);
    expect(avisos.mostrados.length, 1);

    // Si se repone y se vuelve a agotar, avisa otra vez.
    await c.procesarCambioProducto({...agotado, 'disponible': true});
    await c.procesarCambioProducto({...agotado, 'disponible': true, 'stock': 0});
    expect(avisos.mostrados.length, 2);
  });

  test('recordatorio de cierre: avisa a 3 días o menos, no antes', () async {
    final cerca = _FakeAvisos();
    await _iniciar(_FakeSeguimiento(), cerca, hoy: DateTime(2026, 12, 12, 9));
    expect(cerca.mostrados.length, 1);
    expect(cerca.mostrados.first, contains('cierra en 2 días'));

    final lejos = _FakeAvisos();
    await _iniciar(_FakeSeguimiento(), lejos, hoy: DateTime(2026, 12, 5, 9));
    expect(lejos.mostrados, isEmpty);
  });

  test('confirmar la recepción avisa y registra el estado para futuros cambios',
      () async {
    final avisos = _FakeAvisos();
    final c = await _iniciar(_FakeSeguimiento(), avisos);

    await c.confirmarRecepcion(Pedido(
      id: 'abcd1234-y',
      consultoraId: 'u1',
      campanaId: 'c1',
      estado: 'Recibido',
      total: 438,
      enviadoAt: DateTime(2026, 12, 1, 10),
    ));
    expect(avisos.mostrados.single, contains('Bs 438.00'));

    await c.procesarCambioPedido({'id': 'abcd1234-y', 'estado': 'Verificado'});
    expect(avisos.mostrados.length, 2);
    expect(avisos.mostrados.last, contains('"Recibido" → "Verificado"'));
  });
}
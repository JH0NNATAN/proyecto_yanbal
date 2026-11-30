import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:yanbal_pedidos/controllers/cliente_controller.dart';
import 'package:yanbal_pedidos/core/utils/validators.dart';
import 'package:yanbal_pedidos/models/cliente.dart';
import 'package:yanbal_pedidos/services/cliente_service.dart';

class FakeClienteService extends ClienteService {
  final List<Cliente> datos;
  PostgrestException? errorAlCrear;
  PostgrestException? errorAlEliminar;

  FakeClienteService({List<Cliente>? datos}) : datos = datos ?? [];

  @override
  Future<List<Cliente>> listar() async => List.of(datos);

  @override
  Future<Cliente> crear({
    required String nombreCompleto,
    required String telefono,
    String? direccion,
    String? notas,
  }) async {
    if (errorAlCrear != null) throw errorAlCrear!;
    return Cliente(
      id: 'nuevo-$telefono',
      consultoraId: 'u1',
      nombreCompleto: nombreCompleto,
      telefono: telefono,
      direccion: direccion,
      notas: notas,
    );
  }

  @override
  Future<void> eliminar(String id) async {
    if (errorAlEliminar != null) throw errorAlEliminar!;
  }
}

Cliente _cliente(String id, String nombre, String tel) => Cliente(
      id: id,
      consultoraId: 'u1',
      nombreCompleto: nombre,
      telefono: tel,
    );

void main() {
  group('Validators de clientes', () {
    test('nombre obligatorio, longitud y caracteres', () {
      expect(Validators.nombreCliente(''), 'El nombre es obligatorio');
      expect(Validators.nombreCliente('Al'), 'Ingresa al menos 3 caracteres');
      expect(Validators.nombreCliente('Ana123'),
          'El nombre solo puede contener letras y espacios');
      expect(Validators.nombreCliente('María Quispe'), isNull);
    });

    test('teléfono: formato boliviano y normalización', () {
      expect(Validators.telefono(''), 'El teléfono es obligatorio');
      expect(Validators.telefono('12345678'), isNotNull);
      expect(Validators.telefono('7123456'), isNotNull);
      expect(Validators.telefono('71234567'), isNull);
      expect(Validators.telefono('+591 7123-4567'), isNull);
      expect(Validators.normalizarTelefono('+591 7123-4567'), '71234567');
    });
  });

  group('ClienteController', () {
    test('carga y busca por nombre o teléfono', () async {
      final c = ClienteController(FakeClienteService(datos: [
        _cliente('1', 'Ana Pérez', '71111111'),
        _cliente('2', 'Luis Mamani', '72222222'),
      ]));
      await c.cargar();

      expect(c.estado, EstadoClientes.listo);
      expect(c.clientes.length, 2);

      c.buscar('luis');
      expect(c.clientes.length, 1);

      c.buscar('7111');
      expect(c.clientes.first.nombreCompleto, 'Ana Pérez');
    });

    test('sin clientes queda en estado vacío', () async {
      final c = ClienteController(FakeClienteService());
      await c.cargar();
      expect(c.estado, EstadoClientes.vacio);
    });

    test('guardar crea el cliente, normaliza el teléfono y ordena', () async {
      final c = ClienteController(FakeClienteService(datos: [
        _cliente('2', 'Zoila Rojas', '72222222'),
      ]));
      await c.cargar();

      final error = await c.guardar(
        nombreCompleto: '  Ana Pérez ',
        telefono: '+591 7111-1111',
        direccion: '   ',
      );

      expect(error, isNull);
      expect(c.clientes.first.nombreCompleto, 'Ana Pérez');
      expect(c.clientes.first.telefono, '71111111');
      expect(c.clientes.first.direccion, isNull);
      expect(c.total, 2);
    });

    test('teléfono duplicado devuelve mensaje claro', () async {
      final servicio = FakeClienteService();
      servicio.errorAlCrear =
          const PostgrestException(message: 'duplicate', code: '23505');
      final c = ClienteController(servicio);
      await c.cargar();

      final error = await c.guardar(
        nombreCompleto: 'Ana Pérez',
        telefono: '71111111',
      );
      expect(error, 'Ya tienes un cliente registrado con ese teléfono.');
    });

    test('eliminar cliente con pedidos devuelve mensaje claro', () async {
      final servicio = FakeClienteService(datos: [
        _cliente('1', 'Ana Pérez', '71111111'),
      ]);
      servicio.errorAlEliminar =
          const PostgrestException(message: 'fk', code: '23503');
      final c = ClienteController(servicio);
      await c.cargar();

      final error = await c.eliminar(c.clientes.first);
      expect(error, contains('tiene pedidos registrados'));
      expect(c.total, 1);
    });
  });
}
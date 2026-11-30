import 'package:flutter_test/flutter_test.dart';
import 'package:yanbal_pedidos/controllers/catalogo_controller.dart';
import 'package:yanbal_pedidos/models/campana.dart';
import 'package:yanbal_pedidos/models/producto.dart';
import 'package:yanbal_pedidos/services/catalogo_service.dart';

class FakeCatalogoService extends CatalogoService {
  final Campana? campana;
  final List<Producto> lista;
  final bool falla;

  FakeCatalogoService({this.campana, this.lista = const [], this.falla = false});

  @override
  Future<Campana?> campanaVigente() async {
    if (falla) throw Exception('sin red');
    return campana;
  }

  @override
  Future<List<Producto>> productos(String campanaId) async => lista;

  @override
  String? urlImagen(String? path) => null;
}

Producto _producto(String codigo, String nombre, String categoria) => Producto(
      id: codigo,
      campanaId: 'c1',
      codigo: codigo,
      nombre: nombre,
      categoria: categoria,
      precio: 10,
      enPromocion: false,
      stock: 5,
      disponible: true,
    );

final _campana = Campana(
  id: 'c1',
  nombre: 'DEMO Campaña',
  fechaInicio: DateTime(2026, 11, 23),
  fechaCierre: DateTime(2026, 12, 14),
  vigente: true,
);

CatalogoController _controladorConDatos() => CatalogoController(
      FakeCatalogoService(
        campana: _campana,
        lista: [
          _producto('DEMO-001', 'Crema hidratante', 'Cuidado facial'),
          _producto('DEMO-004', 'Labial mate rosa', 'Maquillaje'),
          _producto('DEMO-007', 'Perfume floral', 'Fragancias'),
        ],
      ),
    );

void main() {
  test('carga la campaña vigente y todos los productos', () async {
    final c = _controladorConDatos();
    await c.cargar();

    expect(c.estado, EstadoCatalogo.listo);
    expect(c.productos.length, 3);
    expect(c.categorias, ['Cuidado facial', 'Fragancias', 'Maquillaje']);
  });

  test('busca por nombre y por código sin distinguir mayúsculas', () async {
    final c = _controladorConDatos();
    await c.cargar();

    c.buscar('LABIAL');
    expect(c.productos.map((p) => p.codigo), ['DEMO-004']);

    c.buscar('demo-007');
    expect(c.productos.map((p) => p.codigo), ['DEMO-007']);

    c.buscar('');
    expect(c.productos.length, 3);
  });

  test('filtra por categoría y se combina con la búsqueda', () async {
    final c = _controladorConDatos();
    await c.cargar();

    c.seleccionarCategoria('Maquillaje');
    expect(c.productos.length, 1);

    c.buscar('crema');
    expect(c.productos, isEmpty);

    c.buscar('');
    c.seleccionarCategoria(null);
    expect(c.productos.length, 3);
  });

  test('sin campaña vigente queda en estado vacío', () async {
    final c = CatalogoController(FakeCatalogoService());
    await c.cargar();

    expect(c.estado, EstadoCatalogo.vacio);
    expect(c.mensajeVacio, contains('campaña vigente'));
  });

  test('un fallo de red deja el estado de error', () async {
    final c = CatalogoController(FakeCatalogoService(falla: true));
    await c.cargar();

    expect(c.estado, EstadoCatalogo.error);
    expect(c.mensajeError, isNotNull);
  });
}
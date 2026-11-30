import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/campana.dart';
import '../models/producto.dart';
import '../services/catalogo_service.dart';

enum EstadoCatalogo { cargando, listo, vacio, error }

class CatalogoController extends ChangeNotifier {
  CatalogoController(this._service);

  final CatalogoService _service;

  EstadoCatalogo estado = EstadoCatalogo.cargando;
  String? mensajeError;
  String? mensajeVacio;
  Campana? campana;

  List<Producto> _productos = [];
  String _busqueda = '';
  String? _categoria;
  bool _enCurso = false;

  String? get categoriaSeleccionada => _categoria;

  List<String> get categorias {
    final lista = _productos.map((p) => p.categoria).toSet().toList();
    lista.sort();
    return lista;
  }

  /// Productos tras aplicar búsqueda (nombre o código) y categoría.
  List<Producto> get productos {
    return _productos.where((p) {
      if (_categoria != null && p.categoria != _categoria) return false;
      if (_busqueda.isEmpty) return true;
      return p.nombre.toLowerCase().contains(_busqueda) ||
          p.codigo.toLowerCase().contains(_busqueda);
    }).toList();
  }

  String? urlImagen(Producto p) => _service.urlImagen(p.imagenPath);

  Future<void> cargar({bool silencioso = false}) async {
    if (_enCurso) return;
    _enCurso = true;
    if (!silencioso) {
      estado = EstadoCatalogo.cargando;
      mensajeError = null;
      notifyListeners();
    }

    try {
      final c = await _service.campanaVigente();
      if (c == null) {
        campana = null;
        _productos = [];
        mensajeVacio = 'No hay una campaña vigente por el momento.';
        estado = EstadoCatalogo.vacio;
      } else {
        final lista = await _service.productos(c.id);
        campana = c;
        _productos = lista;
        if (lista.isEmpty) {
          mensajeVacio = 'La campaña "${c.nombre}" aún no tiene productos.';
          estado = EstadoCatalogo.vacio;
        } else {
          estado = EstadoCatalogo.listo;
        }
      }
      mensajeError = null;
    } on PostgrestException catch (e) {
      estado = EstadoCatalogo.error;
      mensajeError = 'No se pudo cargar el catálogo: ${e.message}';
    } catch (_) {
      estado = EstadoCatalogo.error;
      mensajeError = 'No se pudo conectar. Revisa tu conexión a Internet.';
    } finally {
      _enCurso = false;
    }
    notifyListeners();
  }

  void buscar(String texto) {
    _busqueda = texto.trim().toLowerCase();
    notifyListeners();
  }

  void seleccionarCategoria(String? categoria) {
    _categoria = categoria;
    notifyListeners();
  }
}
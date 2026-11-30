import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/utils/validators.dart';
import '../models/cliente.dart';
import '../services/cliente_service.dart';

enum EstadoClientes { cargando, listo, vacio, error }

class ClienteController extends ChangeNotifier {
  ClienteController(this._service);

  final ClienteService _service;

  EstadoClientes estado = EstadoClientes.cargando;
  String? mensajeError;
  bool guardando = false;

  List<Cliente> _clientes = [];
  String _busqueda = '';
  bool _enCurso = false;

  int get total => _clientes.length;

  List<Cliente> get clientes {
    if (_busqueda.isEmpty) return List.unmodifiable(_clientes);
    return _clientes
        .where((c) =>
            c.nombreCompleto.toLowerCase().contains(_busqueda) ||
            c.telefono.contains(_busqueda))
        .toList();
  }

  Future<void> cargar({bool silencioso = false}) async {
    if (_enCurso) return;
    _enCurso = true;
    if (!silencioso) {
      estado = EstadoClientes.cargando;
      mensajeError = null;
      notifyListeners();
    }
    try {
      _clientes = await _service.listar();
      estado = _clientes.isEmpty ? EstadoClientes.vacio : EstadoClientes.listo;
      mensajeError = null;
    } catch (e) {
      estado = EstadoClientes.error;
      mensajeError = _mensajeError(e);
    } finally {
      _enCurso = false;
    }
    notifyListeners();
  }

  void buscar(String texto) {
    _busqueda = texto.trim().toLowerCase();
    notifyListeners();
  }

  /// Crea o actualiza. Devuelve null si salió bien o el mensaje de error.
  Future<String?> guardar({
    Cliente? existente,
    required String nombreCompleto,
    required String telefono,
    String? direccion,
    String? notas,
  }) async {
    if (guardando) return 'Ya se está guardando, espera un momento.';
    guardando = true;
    notifyListeners();

    final nombre = nombreCompleto.trim();
    final tel = Validators.normalizarTelefono(telefono.trim());
    final dir = _vacioANulo(direccion);
    final nota = _vacioANulo(notas);

    try {
      final Cliente guardado;
      if (existente == null) {
        guardado = await _service.crear(
          nombreCompleto: nombre,
          telefono: tel,
          direccion: dir,
          notas: nota,
        );
        _clientes.add(guardado);
      } else {
        guardado = await _service.actualizar(
          existente.id,
          nombreCompleto: nombre,
          telefono: tel,
          direccion: dir,
          notas: nota,
        );
        final i = _clientes.indexWhere((c) => c.id == guardado.id);
        if (i >= 0) {
          _clientes[i] = guardado;
        } else {
          _clientes.add(guardado);
        }
      }
      _ordenar();
      estado = EstadoClientes.listo;
      return null;
    } catch (e) {
      return _mensajeError(e);
    } finally {
      guardando = false;
      notifyListeners();
    }
  }

  /// Devuelve null si se eliminó o el mensaje de error.
  Future<String?> eliminar(Cliente cliente) async {
    try {
      await _service.eliminar(cliente.id);
      _clientes.removeWhere((c) => c.id == cliente.id);
      if (_clientes.isEmpty) estado = EstadoClientes.vacio;
      notifyListeners();
      return null;
    } catch (e) {
      return _mensajeError(e);
    }
  }

  void _ordenar() {
    _clientes.sort((a, b) => a.nombreCompleto
        .toLowerCase()
        .compareTo(b.nombreCompleto.toLowerCase()));
  }

  String? _vacioANulo(String? texto) {
    final t = texto?.trim() ?? '';
    return t.isEmpty ? null : t;
  }

  String _mensajeError(Object e) {
    if (e is PostgrestException) {
      if (e.code == '23505') {
        return 'Ya tienes un cliente registrado con ese teléfono.';
      }
      if (e.code == '23503') {
        return 'No se puede eliminar: el cliente tiene pedidos registrados.';
      }
      return 'Error del servidor: ${e.message}';
    }
    return 'No se pudo conectar. Revisa tu conexión a Internet.';
  }
}
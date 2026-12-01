import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/pedido.dart';
import '../services/pedido_service.dart';

enum EstadoListaPedidos { cargando, listo, vacio, error }

class PedidosController extends ChangeNotifier {
  PedidosController(this._service);

  final PedidoService _service;

  EstadoListaPedidos estado = EstadoListaPedidos.cargando;
  String? mensajeError;

  List<Pedido> _pedidos = [];
  String? _filtro;
  bool _enCurso = false;
  bool _descartado = false;

  String? get filtro => _filtro;

  List<Pedido> get pedidos {
    final f = _filtro;
    if (f == null) return List.unmodifiable(_pedidos);
    return _pedidos.where((p) => p.estado == f).toList();
  }

  /// Cantidad de pedidos por estado (null = todos).
  int contar(String? estadoPedido) {
    if (estadoPedido == null) return _pedidos.length;
    return _pedidos.where((p) => p.estado == estadoPedido).length;
  }

  Future<void> cargar({bool silencioso = false}) async {
    if (_enCurso) return;
    _enCurso = true;
    if (!silencioso) {
      estado = EstadoListaPedidos.cargando;
      mensajeError = null;
      notifyListeners();
    }
    try {
      _pedidos = await _service.listar();
      estado = _pedidos.isEmpty
          ? EstadoListaPedidos.vacio
          : EstadoListaPedidos.listo;
      mensajeError = null;
    } catch (e) {
      // En una actualización silenciosa se conserva la lista que ya se tenía.
      if (!(silencioso && _pedidos.isNotEmpty)) {
        estado = EstadoListaPedidos.error;
        mensajeError = _mensajeError(e);
      }
    } finally {
      _enCurso = false;
    }
    notifyListeners();
  }

  void filtrar(String? estadoPedido) {
    _filtro = estadoPedido;
    notifyListeners();
  }

  String _mensajeError(Object e) {
    if (e is PostgrestException) return 'Error del servidor: ${e.message}';
    return 'No se pudo conectar. Revisa tu conexión a Internet.';
  }

  @override
  void notifyListeners() {
    if (!_descartado) super.notifyListeners();
  }

  @override
  void dispose() {
    _descartado = true;
    super.dispose();
  }
}
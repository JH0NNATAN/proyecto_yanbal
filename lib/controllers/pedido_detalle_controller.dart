import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/utils/estado_pedido.dart';
import '../models/pedido.dart';
import '../services/pedido_service.dart';

enum EstadoDetallePedido { cargando, listo, error }

class PedidoDetalleController extends ChangeNotifier {
  PedidoDetalleController(
    this._service,
    this.pedidoId, {
    required this.esAdmin,
  });

  final PedidoService _service;
  final String pedidoId;
  final bool esAdmin;

  EstadoDetallePedido estado = EstadoDetallePedido.cargando;
  String? mensajeError;
  bool ocupado = false;
  Pedido? pedido;
  bool _descartado = false;

  Future<void> cargar() async {
    estado = EstadoDetallePedido.cargando;
    mensajeError = null;
    notifyListeners();
    try {
      pedido = await _service.detalle(pedidoId);
      estado = EstadoDetallePedido.listo;
    } catch (e) {
      estado = EstadoDetallePedido.error;
      mensajeError = _mensajeError(e);
    }
    notifyListeners();
  }

  /// Avanza al siguiente estado. Devuelve null si salió bien o el mensaje de error.
  Future<String?> avanzarEstado() async {
    if (!esAdmin) {
      return 'Solo el personal administrativo puede cambiar el estado.';
    }
    if (ocupado) return 'Espera un momento, se está procesando otra operación.';
    final actual = pedido;
    if (actual == null) return 'No se pudo cargar el pedido.';
    final siguiente = siguienteEstado(actual.estado);
    if (siguiente == null) return 'El pedido ya fue despachado.';

    ocupado = true;
    notifyListeners();
    try {
      pedido = await _service.cambiarEstado(actual.id, siguiente);
      return null;
    } catch (e) {
      return _mensajeError(e);
    } finally {
      ocupado = false;
      notifyListeners();
    }
  }

  String _mensajeError(Object e) {
    if (e is PostgrestException) {
      switch (e.code) {
        case 'P0001': // regla del servidor (transición no permitida)
          return e.message;
        case 'PGRST116': // 0 filas: sin permiso o el pedido no existe
        case '42501':
          return 'No tienes permiso para realizar esta operación.';
        default:
          return 'Error del servidor: ${e.message}';
      }
    }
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
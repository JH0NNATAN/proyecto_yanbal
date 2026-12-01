import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/campana.dart';
import '../models/consolidacion.dart';
import '../models/pedido.dart';
import '../services/catalogo_service.dart';
import '../services/consolidacion_service.dart';

enum EstadoConsolidacion { cargando, listo, vacio, sinCampana, error }

class ConsolidacionController extends ChangeNotifier {
  ConsolidacionController(this._service, this._catalogo);

  final ConsolidacionService _service;
  final CatalogoService _catalogo;

  EstadoConsolidacion estado = EstadoConsolidacion.cargando;
  String? mensajeError;
  bool enviando = false;

  Campana? campana;
  List<BorradorConsolidable> borradores = [];
  List<LineaConsolidada> lineas = [];

  /// Pedido ya enviado (null mientras no se haya enviado).
  Pedido? resultado;

  /// Total mostrado en pantalla justo antes de enviar.
  double totalPrevio = 0;

  double get total => borradores.fold(0.0, (suma, b) => suma + b.total);
  int get unidades => borradores.fold(0, (suma, b) => suma + b.unidades);
  int get productos => lineas.length;

  Future<void> cargar() async {
    estado = EstadoConsolidacion.cargando;
    mensajeError = null;
    notifyListeners();

    try {
      final c = await _catalogo.campanaVigente();
      if (c == null) {
        campana = null;
        borradores = [];
        lineas = [];
        estado = EstadoConsolidacion.sinCampana;
      } else {
        campana = c;
        final lista = await _service.borradores(c.id);
        borradores = lista.where((b) => b.detalles.isNotEmpty).toList();
        borradores.sort((a, b) => a.clienteNombre
            .toLowerCase()
            .compareTo(b.clienteNombre.toLowerCase()));
        lineas = LineaConsolidada.consolidar(borradores);
        estado = borradores.isEmpty
            ? EstadoConsolidacion.vacio
            : EstadoConsolidacion.listo;
      }
    } catch (e) {
      estado = EstadoConsolidacion.error;
      mensajeError = _mensajeError(e);
    }
    notifyListeners();
  }

  /// Envía el pedido. Devuelve null si salió bien o el mensaje de error.
  Future<String?> enviar() async {
    if (resultado != null) return 'Este pedido ya fue enviado.';
    if (enviando) return 'Ya se está enviando el pedido, espera un momento.';
    if (lineas.isEmpty) return 'No hay productos para enviar.';
    final c = campana;
    if (c == null) return 'No hay una campaña vigente.';

    enviando = true;
    totalPrevio = total;
    notifyListeners();

    final String id;
    try {
      id = await _service.enviar(c.id);
    } catch (e) {
      enviando = false;
      notifyListeners();
      return _mensajeError(e);
    }

    try {
      resultado = await _service.pedido(id);
    } catch (_) {
      // El envío sí se realizó; solo falló la lectura de la confirmación.
      enviando = false;
      notifyListeners();
      await cargar();
      return 'El pedido se envió correctamente, pero no se pudo cargar la '
          'confirmación. Revisa tu historial de pedidos.';
    }

    enviando = false;
    notifyListeners();
    return null;
  }

  String _mensajeError(Object e) {
    if (e is PostgrestException) {
      switch (e.code) {
        case 'P0001': // reglas del servidor (sin productos, campaña, stock)
          return e.message;
        case 'PGRST202':
          return 'La función de envío no está disponible en el servidor.';
        case '42501':
          return 'No tienes permiso para enviar pedidos.';
        default:
          return 'Error del servidor: ${e.message}';
      }
    }
    return 'No se pudo conectar. Revisa tu conexión a Internet.';
  }
}
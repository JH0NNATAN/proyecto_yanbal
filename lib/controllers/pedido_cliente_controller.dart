import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/campana.dart';
import '../models/cliente.dart';
import '../models/pedido_cliente.dart';
import '../models/producto.dart';
import '../services/catalogo_service.dart';
import '../services/pedido_cliente_service.dart';

enum EstadoPedidoCliente { cargando, listo, sinCampana, error }

class PedidoClienteController extends ChangeNotifier {
  PedidoClienteController(this._service, this._catalogo, this.cliente);

  static const int maxPorProducto = 99;

  final PedidoClienteService _service;
  final CatalogoService _catalogo;
  final Cliente cliente;

  EstadoPedidoCliente estado = EstadoPedidoCliente.cargando;
  String? mensajeError;
  bool ocupado = false;

  Campana? campana;
  PedidoCliente? pedido;
  List<DetallePedidoCliente> detalles = [];

  double get total => detalles.fold(0.0, (suma, d) => suma + d.subtotal);
  int get unidades => detalles.fold(0, (suma, d) => suma + d.cantidad);

  int cantidadDe(String productoId) => detalles
      .where((d) => d.productoId == productoId)
      .fold(0, (suma, d) => suma + d.cantidad);

  Future<void> cargar() async {
    estado = EstadoPedidoCliente.cargando;
    mensajeError = null;
    notifyListeners();

    try {
      final c = await _catalogo.campanaVigente();
      if (c == null) {
        campana = null;
        pedido = null;
        detalles = [];
        estado = EstadoPedidoCliente.sinCampana;
      } else {
        campana = c;
        final borrador = await _service.borradorDe(cliente.id, c.id);
        pedido = borrador;
        detalles =
            borrador == null ? [] : await _service.detalles(borrador.id);
        _ordenar();
        estado = EstadoPedidoCliente.listo;
      }
    } catch (e) {
      estado = EstadoPedidoCliente.error;
      mensajeError = _mensajeError(e);
    }
    notifyListeners();
  }

  /// Agrega un producto. Devuelve null si salió bien o el mensaje de error.
  Future<String?> agregar(Producto producto, int cantidad) async {
    if (ocupado) return 'Espera un momento, se está procesando otra operación.';
    if (cantidad < 1) return 'La cantidad debe ser mayor a 0.';
    if (producto.agotado) return 'El producto está agotado.';
    final c = campana;
    if (c == null) return 'No hay una campaña vigente.';

    final existente = _detalleDe(producto.id);
    final ya = existente?.cantidad ?? 0;
    final totalProducto = ya + cantidad;
    final stock = producto.stock;

    if (stock != null && totalProducto > stock) {
      return ya == 0
          ? 'Solo hay $stock unidades disponibles.'
          : 'Solo hay $stock unidades disponibles (ya tienes $ya en el pedido).';
    }
    if (totalProducto > maxPorProducto) {
      return 'Máximo $maxPorProducto unidades por producto.';
    }

    _ocupar(true);
    try {
      final actual = pedido ?? await _obtenerOCrearBorrador(c.id);
      pedido = actual;

      final DetallePedidoCliente fila;
      if (existente == null) {
        fila = await _service.agregarDetalle(actual.id, producto.id, cantidad);
      } else {
        fila = await _service.actualizarCantidad(existente.id, totalProducto);
      }
      _reemplazar(fila);
      return null;
    } catch (e) {
      return _mensajeError(e);
    } finally {
      _ocupar(false);
    }
  }

  Future<String?> cambiarCantidad(DetallePedidoCliente detalle, int nueva) async {
    if (ocupado) return 'Espera un momento, se está procesando otra operación.';
    if (nueva < 1) return 'La cantidad mínima es 1.';
    if (nueva > maxPorProducto) {
      return 'Máximo $maxPorProducto unidades por producto.';
    }

    _ocupar(true);
    try {
      final fila = await _service.actualizarCantidad(detalle.id, nueva);
      _reemplazar(fila);
      return null;
    } catch (e) {
      return _mensajeError(e);
    } finally {
      _ocupar(false);
    }
  }

  Future<String?> quitar(DetallePedidoCliente detalle) async {
    if (ocupado) return 'Espera un momento, se está procesando otra operación.';
    _ocupar(true);
    try {
      await _service.eliminarDetalle(detalle.id);
      detalles.removeWhere((d) => d.id == detalle.id);
      return null;
    } catch (e) {
      return _mensajeError(e);
    } finally {
      _ocupar(false);
    }
  }

  Future<String?> vaciar() async {
    final actual = pedido;
    if (actual == null) return null;
    if (ocupado) return 'Espera un momento, se está procesando otra operación.';

    _ocupar(true);
    try {
      await _service.eliminarBorrador(actual.id);
      pedido = null;
      detalles = [];
      return null;
    } catch (e) {
      return _mensajeError(e);
    } finally {
      _ocupar(false);
    }
  }

  DetallePedidoCliente? _detalleDe(String productoId) {
    for (final d in detalles) {
      if (d.productoId == productoId) return d;
    }
    return null;
  }

  Future<PedidoCliente> _obtenerOCrearBorrador(String campanaId) async {
    try {
      return await _service.crearBorrador(cliente.id, campanaId);
    } on PostgrestException catch (e) {
      // Otro intento ya lo había creado: se reutiliza.
      if (e.code == '23505') {
        final existente = await _service.borradorDe(cliente.id, campanaId);
        if (existente != null) return existente;
      }
      rethrow;
    }
  }

  void _reemplazar(DetallePedidoCliente fila) {
    final i = detalles.indexWhere((d) => d.id == fila.id);
    if (i >= 0) {
      detalles[i] = fila;
    } else {
      detalles.add(fila);
    }
    _ordenar();
  }

  void _ordenar() {
    detalles.sort((a, b) => (a.productoNombre ?? '')
        .toLowerCase()
        .compareTo((b.productoNombre ?? '').toLowerCase()));
  }

  void _ocupar(bool valor) {
    ocupado = valor;
    notifyListeners();
  }

  String _mensajeError(Object e) {
    if (e is PostgrestException) {
      switch (e.code) {
        case 'P0001': // reglas del servidor (stock, disponibilidad, campaña)
          return e.message;
        case '23505':
          return 'Ese producto ya está en el pedido. Actualiza e inténtalo de nuevo.';
        case '42501':
          return 'No tienes permiso para realizar esta operación.';
        default:
          return 'Error del servidor: ${e.message}';
      }
    }
    return 'No se pudo conectar. Revisa tu conexión a Internet.';
  }
}
import 'package:flutter/foundation.dart';

import '../core/utils/formatters.dart';
import '../models/campana.dart';
import '../models/pedido.dart';
import '../services/catalogo_service.dart';
import '../services/notificacion_service.dart';
import '../services/seguimiento_service.dart';

enum TipoNotificacion { recepcion, estado, agotado, cierre }

class NotificacionApp {
  final TipoNotificacion tipo;
  final String titulo;
  final String cuerpo;
  final DateTime hora;
  bool leida;

  NotificacionApp({
    required this.tipo,
    required this.titulo,
    required this.cuerpo,
    required this.hora,
    this.leida = false,
  });
}

/// Días que faltan para el cierre (0 = cierra hoy, negativo = ya cerró).
int diasParaCierre(Campana campana, DateTime hoy) {
  final cierre = DateTime(
    campana.fechaCierre.year,
    campana.fechaCierre.month,
    campana.fechaCierre.day,
  );
  final dia = DateTime(hoy.year, hoy.month, hoy.day);
  return cierre.difference(dia).inDays;
}

class NotificacionesController extends ChangeNotifier {
  NotificacionesController(
    this._datos,
    this._catalogo,
    this._avisos, {
    DateTime Function()? ahora,
  }) : _ahora = ahora ?? DateTime.now;

  final SeguimientoService _datos;
  final CatalogoService _catalogo;
  final NotificacionService _avisos;
  final DateTime Function() _ahora;

  final List<NotificacionApp> notificaciones = [];

  Map<String, String> _estados = {};
  final Set<String> _agotadosAvisados = {};
  bool _iniciado = false;
  bool _descartado = false;

  int get noLeidas => notificaciones.where((n) => !n.leida).length;

  Future<void> iniciar(String consultoraId) async {
    if (_iniciado) return;
    _iniciado = true;

    await _avisos.inicializar();
    try {
      _estados = await _datos.estadosActuales();
    } catch (e) {
      debugPrint('No se pudo leer el estado inicial de los pedidos: $e');
    }

    _datos.suscribir(
      consultoraId: consultoraId,
      alCambiarPedido: procesarCambioPedido,
      alCambiarProducto: procesarCambioProducto,
    );

    await _recordatorioCierre();
  }

  /// Aviso de confirmación de recepción tras un envío exitoso.
  Future<void> confirmarRecepcion(Pedido pedido) async {
    _estados[pedido.id] = pedido.estado;
    await _registrar(
      TipoNotificacion.recepcion,
      'Pedido recibido',
      'Tu pedido ${numeroPedido(pedido.id)} por ${formatoBs(pedido.total)} '
          'fue recibido por la empresa.',
    );
  }

  /// Procesa una actualización de la tabla `pedidos` (Realtime).
  Future<void> procesarCambioPedido(Map<String, dynamic> registro) async {
    final id = registro['id'] as String?;
    final estado = registro['estado'] as String?;
    if (id == null || estado == null) return;

    final anterior = _estados[id];
    _estados[id] = estado;
    if (anterior == estado) return;
    if (anterior == null && estado == 'Recibido') return; // pedido recién creado

    final detalle = anterior == null
        ? 'Pedido ${numeroPedido(id)}: ahora está "$estado".'
        : 'Pedido ${numeroPedido(id)}: "$anterior" → "$estado".';
    await _registrar(TipoNotificacion.estado, 'Tu pedido cambió de estado', detalle);
  }

  /// Procesa una actualización de la tabla `productos` (Realtime).
  Future<void> procesarCambioProducto(Map<String, dynamic> registro) async {
    final id = registro['id'] as String?;
    if (id == null) return;

    final disponible = registro['disponible'] as bool? ?? true;
    final stock = registro['stock'] as int?;
    final agotado = !disponible || (stock != null && stock <= 0);

    if (!agotado) {
      _agotadosAvisados.remove(id); // si se repone, podrá avisar otra vez
      return;
    }
    if (_agotadosAvisados.contains(id)) return;

    bool enPedido;
    try {
      enPedido = await _datos.productoEnBorradores(id);
    } catch (_) {
      enPedido = false;
    }
    if (!enPedido) return;

    _agotadosAvisados.add(id);
    final nombre = registro['nombre'] ?? 'Un producto';
    final codigo = registro['codigo'] ?? '';
    await _registrar(
      TipoNotificacion.agotado,
      'Producto agotado',
      '"$nombre" ($codigo) se agotó y está en un pedido tuyo sin enviar. '
          'Revisa tus pedidos antes de enviarlos.',
    );
  }

  Future<void> _recordatorioCierre() async {
    try {
      final campana = await _catalogo.campanaVigente();
      if (campana == null) return;
      final dias = diasParaCierre(campana, _ahora());
      if (dias < 0 || dias > 3) return;

      final cuando = dias == 0
          ? 'cierra hoy'
          : dias == 1
              ? 'cierra mañana'
              : 'cierra en $dias días';
      await _registrar(
        TipoNotificacion.cierre,
        'Recordatorio de cierre de campaña',
        'La campaña "${campana.nombre}" $cuando '
            '(${formatoFecha(campana.fechaCierre)}). Envía tus pedidos a tiempo.',
      );
    } catch (e) {
      debugPrint('No se pudo generar el recordatorio de cierre: $e');
    }
  }

  void marcarTodasLeidas() {
    var cambio = false;
    for (final n in notificaciones) {
      if (!n.leida) {
        n.leida = true;
        cambio = true;
      }
    }
    if (cambio) notifyListeners();
  }

  Future<void> _registrar(
    TipoNotificacion tipo,
    String titulo,
    String cuerpo,
  ) async {
    if (_descartado) return;
    notificaciones.insert(
      0,
      NotificacionApp(tipo: tipo, titulo: titulo, cuerpo: cuerpo, hora: _ahora()),
    );
    notifyListeners();
    try {
      await _avisos.mostrar(titulo: titulo, cuerpo: cuerpo);
    } catch (e) {
      debugPrint('No se pudo mostrar la notificación: $e');
    }
  }

  @override
  void notifyListeners() {
    if (!_descartado) super.notifyListeners();
  }

  @override
  void dispose() {
    _descartado = true;
    _datos.cancelar();
    super.dispose();
  }
}
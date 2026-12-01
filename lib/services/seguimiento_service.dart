import 'package:supabase_flutter/supabase_flutter.dart';

import 'supabase_service.dart';

/// Consultas de apoyo y suscripciones Realtime para las notificaciones.
class SeguimientoService {
  SupabaseClient get _client => SupabaseService.client;

  RealtimeChannel? _canalPedidos;
  RealtimeChannel? _canalProductos;

  /// Estado actual de los pedidos de la consultora (RLS limita a los suyos).
  Future<Map<String, String>> estadosActuales() async {
    final data = await _client.from('pedidos').select('id, estado');
    return {for (final f in data) f['id'] as String: f['estado'] as String};
  }

  /// ¿El producto está en algún pedido de la consultora que aún no se envió?
  Future<bool> productoEnBorradores(String productoId) async {
    final data = await _client
        .from('detalle_pedido_cliente')
        .select('id, pedidos_cliente!inner(estado)')
        .eq('producto_id', productoId)
        .eq('pedidos_cliente.estado', 'borrador')
        .limit(1);
    return data.isNotEmpty;
  }

  void suscribir({
    required String consultoraId,
    required void Function(Map<String, dynamic>) alCambiarPedido,
    required void Function(Map<String, dynamic>) alCambiarProducto,
  }) {
    cancelar();

    _canalPedidos = _client
        .channel('pedidos-$consultoraId')
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'pedidos',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'consultora_id',
            value: consultoraId,
          ),
          callback: (payload) => alCambiarPedido(payload.newRecord),
        )
        .subscribe();

    _canalProductos = _client
        .channel('productos-$consultoraId')
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'productos',
          callback: (payload) => alCambiarProducto(payload.newRecord),
        )
        .subscribe();
  }

  Future<void> cancelar() async {
    final canales = [_canalPedidos, _canalProductos];
    _canalPedidos = null;
    _canalProductos = null;
    for (final canal in canales) {
      if (canal != null) await _client.removeChannel(canal);
    }
  }
}
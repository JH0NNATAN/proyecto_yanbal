import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/pedido_cliente.dart';
import 'supabase_service.dart';

class PedidoClienteService {
  SupabaseClient get _client => SupabaseService.client;

  static const String _columnasDetalle = '*, productos(codigo, nombre)';

  Future<PedidoCliente?> borradorDe(String clienteId, String campanaId) async {
    final data = await _client
        .from('pedidos_cliente')
        .select()
        .eq('cliente_id', clienteId)
        .eq('campana_id', campanaId)
        .eq('estado', 'borrador')
        .maybeSingle();
    return data == null ? null : PedidoCliente.fromJson(data);
  }

  Future<PedidoCliente> crearBorrador(String clienteId, String campanaId) async {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) throw StateError('No hay sesión iniciada');

    final data = await _client
        .from('pedidos_cliente')
        .insert({
          'consultora_id': uid,
          'cliente_id': clienteId,
          'campana_id': campanaId,
        })
        .select()
        .single();
    return PedidoCliente.fromJson(data);
  }

  Future<List<DetallePedidoCliente>> detalles(String pedidoClienteId) async {
    final data = await _client
        .from('detalle_pedido_cliente')
        .select(_columnasDetalle)
        .eq('pedido_cliente_id', pedidoClienteId);
    return data.map(DetallePedidoCliente.fromJson).toList();
  }

  Future<DetallePedidoCliente> agregarDetalle(
    String pedidoClienteId,
    String productoId,
    int cantidad,
  ) async {
    final data = await _client
        .from('detalle_pedido_cliente')
        .insert({
          'pedido_cliente_id': pedidoClienteId,
          'producto_id': productoId,
          'cantidad': cantidad,
        })
        .select(_columnasDetalle)
        .single();
    return DetallePedidoCliente.fromJson(data);
  }

  Future<DetallePedidoCliente> actualizarCantidad(
    String detalleId,
    int cantidad,
  ) async {
    final data = await _client
        .from('detalle_pedido_cliente')
        .update({'cantidad': cantidad})
        .eq('id', detalleId)
        .select(_columnasDetalle)
        .single();
    return DetallePedidoCliente.fromJson(data);
  }

  Future<void> eliminarDetalle(String detalleId) async {
    await _client.from('detalle_pedido_cliente').delete().eq('id', detalleId);
  }

  /// Elimina el borrador completo (sus detalles se borran en cascada).
  Future<void> eliminarBorrador(String pedidoClienteId) async {
    await _client.from('pedidos_cliente').delete().eq('id', pedidoClienteId);
  }
}
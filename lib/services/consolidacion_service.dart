import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/consolidacion.dart';
import '../models/pedido.dart';
import 'supabase_service.dart';

class ConsolidacionService {
  SupabaseClient get _client => SupabaseService.client;

  /// Pedidos en borrador de la consultora para la campaña (RLS limita a los suyos).
  Future<List<BorradorConsolidable>> borradores(String campanaId) async {
    final data = await _client
        .from('pedidos_cliente')
        .select(
          'id, clientes(nombre_completo, telefono), '
          'detalle_pedido_cliente(*, productos(codigo, nombre))',
        )
        .eq('campana_id', campanaId)
        .eq('estado', 'borrador');
    return data.map(BorradorConsolidable.fromJson).toList();
  }

  /// Llama a la función del servidor que consolida y envía. Devuelve el id.
  Future<String> enviar(String campanaId) async {
    final id = await _client.rpc(
      'enviar_pedido',
      params: {'p_campana_id': campanaId},
    );
    return id.toString();
  }

  Future<Pedido> pedido(String id) async {
    final data = await _client.from('pedidos').select().eq('id', id).single();
    return Pedido.fromJson(data);
  }
}
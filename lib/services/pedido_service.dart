import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/pedido.dart';
import 'supabase_service.dart';

/// Pedidos enviados. RLS decide qué ve cada rol: la consultora solo los suyos
/// y el administrador todos.
class PedidoService {
  SupabaseClient get _client => SupabaseService.client;

  static const String _columnasLista = '*, perfiles(nombre_completo)';
  static const String _columnasCompleto =
      '*, perfiles(nombre_completo), detalle_pedido(*, productos(codigo, nombre))';

  Future<List<Pedido>> listar() async {
    final data = await _client
        .from('pedidos')
        .select(_columnasLista)
        .order('enviado_at', ascending: false)
        .limit(200);
    return data.map(Pedido.fromJson).toList();
  }

  Future<Pedido> detalle(String id) async {
    final data =
        await _client.from('pedidos').select(_columnasCompleto).eq('id', id).single();
    return Pedido.fromJson(data);
  }

  Future<Pedido> cambiarEstado(String id, String estado) async {
    final data = await _client
        .from('pedidos')
        .update({'estado': estado})
        .eq('id', id)
        .select(_columnasCompleto)
        .single();
    return Pedido.fromJson(data);
  }
}
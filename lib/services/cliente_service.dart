import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/cliente.dart';
import 'supabase_service.dart';

class ClienteService {
  SupabaseClient get _client => SupabaseService.client;

  Future<List<Cliente>> listar() async {
    final data =
        await _client.from('clientes').select().order('nombre_completo');
    return data.map(Cliente.fromJson).toList();
  }

  Future<Cliente> crear({
    required String nombreCompleto,
    required String telefono,
    String? direccion,
    String? notas,
  }) async {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) throw StateError('No hay sesión iniciada');

    final data = await _client
        .from('clientes')
        .insert(Cliente.toInsertJson(
          consultoraId: uid,
          nombreCompleto: nombreCompleto,
          telefono: telefono,
          direccion: direccion,
          notas: notas,
        ))
        .select()
        .single();
    return Cliente.fromJson(data);
  }

  Future<Cliente> actualizar(
    String id, {
    required String nombreCompleto,
    required String telefono,
    String? direccion,
    String? notas,
  }) async {
    final data = await _client
        .from('clientes')
        .update({
          'nombre_completo': nombreCompleto,
          'telefono': telefono,
          'direccion': direccion,
          'notas': notas,
        })
        .eq('id', id)
        .select()
        .single();
    return Cliente.fromJson(data);
  }

  Future<void> eliminar(String id) async {
    await _client.from('clientes').delete().eq('id', id);
  }
}
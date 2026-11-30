import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/perfil.dart';
import 'supabase_service.dart';

class AuthService {
  SupabaseClient get _client => SupabaseService.client;

  Session? get sesionActual => _client.auth.currentSession;

  Stream<AuthState> get cambios => _client.auth.onAuthStateChange;

  Future<void> iniciarSesion(String correo, String contrasena) async {
    await _client.auth.signInWithPassword(
      email: correo.trim(),
      password: contrasena,
    );
  }

  Future<void> cerrarSesion() => _client.auth.signOut();

  /// Lee el perfil (y el rol) del usuario autenticado. Devuelve null si no existe.
  Future<Perfil?> obtenerPerfil() async {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) return null;
    final data =
        await _client.from('perfiles').select().eq('id', uid).maybeSingle();
    return data == null ? null : Perfil.fromJson(data);
  }
}
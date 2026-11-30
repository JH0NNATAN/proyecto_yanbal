import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/config/app_config.dart';

/// Punto único de acceso al cliente de Supabase.
class SupabaseService {
  static Future<void> initialize() async {
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
        publishableKey: AppConfig.supabaseAnonKey,
    );
  }

  static SupabaseClient get client => Supabase.instance.client;

  /// Consulta mínima para comprobar conexión y existencia de la tabla.
  /// Sin sesión, RLS devuelve 0 filas (eso es normal); lanza si hay error.
  static Future<void> probarConexion() async {
    await client.from('campanas').select('id').limit(1);
  }
}
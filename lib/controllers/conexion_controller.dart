import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/supabase_service.dart';

enum EstadoConexion { sinProbar, probando, ok, error }

class ConexionController extends ChangeNotifier {
  EstadoConexion estado = EstadoConexion.sinProbar;
  String? mensaje;

  Future<void> probar() async {
    if (estado == EstadoConexion.probando) return; // evita pulsaciones repetidas
    estado = EstadoConexion.probando;
    mensaje = null;
    notifyListeners();

    try {
      await SupabaseService.probarConexion();
      estado = EstadoConexion.ok;
      mensaje = 'Conexión correcta: Supabase respondió y la tabla '
          '"campanas" existe.';
    } on PostgrestException catch (e) {
      if (e.code == '42501') {
        // Sin sesión el acceso está denegado a propósito (seguridad).
        estado = EstadoConexion.ok;
        mensaje = 'Conexión correcta: Supabase respondió y la tabla '
            '"campanas" existe. El acceso sin iniciar sesión está '
            'denegado, como debe ser.';
      } else {
        estado = EstadoConexion.error;
        mensaje = 'Supabase respondió con un error: ${e.message}';
      }
    } catch (e) {
      estado = EstadoConexion.error;
      mensaje = 'No se pudo conectar: $e';
    }
    notifyListeners();
  }
}
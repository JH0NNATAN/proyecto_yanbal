import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/perfil.dart';
import '../services/auth_service.dart';

enum EstadoAuth { iniciando, noAutenticado, autenticando, autenticado }

class AuthController extends ChangeNotifier {
  AuthController(this._service);

  final AuthService _service;
  StreamSubscription<AuthState>? _suscripcion;

  EstadoAuth estado = EstadoAuth.iniciando;
  Perfil? perfil;
  String? error;

  /// Restaura la sesión guardada (si existe) y escucha cierres de sesión.
  Future<void> iniciar() async {
    _suscripcion = _service.cambios.listen((datos) {
      if (datos.event == AuthChangeEvent.signedOut &&
          estado == EstadoAuth.autenticado) {
        perfil = null;
        estado = EstadoAuth.noAutenticado;
        notifyListeners();
      }
    });

    if (_service.sesionActual == null) {
      estado = EstadoAuth.noAutenticado;
      notifyListeners();
      return;
    }
    await _cargarPerfil();
  }

  Future<void> iniciarSesion(String correo, String contrasena) async {
    if (estado == EstadoAuth.autenticando) return; // evita pulsaciones repetidas
    estado = EstadoAuth.autenticando;
    error = null;
    notifyListeners();

    try {
      await _service.iniciarSesion(correo, contrasena);
    } on AuthException catch (e) {
      estado = EstadoAuth.noAutenticado;
      error = _mensajeAuth(e);
      notifyListeners();
      return;
    } catch (_) {
      estado = EstadoAuth.noAutenticado;
      error = 'No se pudo conectar. Revisa tu conexión a Internet.';
      notifyListeners();
      return;
    }
    await _cargarPerfil();
  }

  Future<void> cerrarSesion() async {
    try {
      await _service.cerrarSesion();
    } catch (_) {
      // La sesión local se descarta igualmente.
    }
    perfil = null;
    error = null;
    estado = EstadoAuth.noAutenticado;
    notifyListeners();
  }

  Future<void> _cargarPerfil() async {
    try {
      final p = await _service.obtenerPerfil();
      if (p == null) {
        await _rechazar(
          'No se encontró tu perfil. Contacta al administrador.',
          cerrarSesion: true,
        );
        return;
      }
      if (!p.activo) {
        await _rechazar(
          'Tu cuenta está desactivada. Contacta al administrador.',
          cerrarSesion: true,
        );
        return;
      }
      perfil = p;
      error = null;
      estado = EstadoAuth.autenticado;
      notifyListeners();
    } on PostgrestException catch (e) {
      await _rechazar('No se pudo cargar tu perfil: ${e.message}');
    } catch (_) {
      await _rechazar('No se pudo cargar tu perfil. Revisa tu conexión.');
    }
  }

  Future<void> _rechazar(String mensaje, {bool cerrarSesion = false}) async {
    if (cerrarSesion) {
      try {
        await _service.cerrarSesion();
      } catch (_) {}
    }
    perfil = null;
    error = mensaje;
    estado = EstadoAuth.noAutenticado;
    notifyListeners();
  }

  String _mensajeAuth(AuthException e) {
    final m = e.message.toLowerCase();
    if (m.contains('invalid login') || m.contains('invalid credentials')) {
      return 'Correo o contraseña incorrectos.';
    }
    if (m.contains('not confirmed')) {
      return 'Tu correo aún no está confirmado.';
    }
    if (m.contains('rate limit') || e.statusCode == '429') {
      return 'Demasiados intentos. Espera un momento e inténtalo de nuevo.';
    }
    return 'No se pudo iniciar sesión. Inténtalo nuevamente.';
  }

  @override
  void dispose() {
    _suscripcion?.cancel();
    super.dispose();
  }
}
import 'package:flutter/material.dart';

import 'controllers/auth_controller.dart';
import 'core/constants/app_constants.dart';
import 'core/theme/app_theme.dart';
import 'services/auth_service.dart';
import 'views/auth/auth_gate.dart';
import 'views/shared/estado_conexion_view.dart';

class YanbalApp extends StatefulWidget {
  final bool configurado;
  final String? errorInicio;

  const YanbalApp({super.key, required this.configurado, this.errorInicio});

  @override
  State<YanbalApp> createState() => _YanbalAppState();
}

class _YanbalAppState extends State<YanbalApp> {
  final GlobalKey<NavigatorState> _navegador = GlobalKey<NavigatorState>();
  AuthController? _auth;

  @override
  void initState() {
    super.initState();
    if (widget.configurado && widget.errorInicio == null) {
      final auth = AuthController(AuthService());
      auth.addListener(_alCambiarAuth);
      _auth = auth;
      auth.iniciar();
    }
  }

  /// Si la sesión se cierra, vuelve a la pantalla raíz (login).
  void _alCambiarAuth() {
    final auth = _auth;
    if (auth != null && auth.estado == EstadoAuth.noAutenticado) {
      _navegador.currentState?.popUntil((ruta) => ruta.isFirst);
    }
  }

  @override
  void dispose() {
    _auth?.removeListener(_alCambiarAuth);
    _auth?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = _auth;

    return MaterialApp(
      navigatorKey: _navegador,
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: auth == null
          ? EstadoConexionView(
              configurado: widget.configurado,
              errorInicio: widget.errorInicio,
            )
          : AuthGate(controller: auth),
    );
  }
}
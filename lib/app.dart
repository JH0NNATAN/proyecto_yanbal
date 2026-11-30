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
  AuthController? _auth;

  @override
  void initState() {
    super.initState();
    if (widget.configurado && widget.errorInicio == null) {
      final auth = AuthController(AuthService());
      _auth = auth;
      auth.iniciar();
    }
  }

  @override
  void dispose() {
    _auth?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = _auth;

    return MaterialApp(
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
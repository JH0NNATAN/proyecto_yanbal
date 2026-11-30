import 'package:flutter/material.dart';

import 'core/constants/app_constants.dart';
import 'core/theme/app_theme.dart';
import 'views/shared/estado_conexion_view.dart';

class YanbalApp extends StatelessWidget {
  final bool configurado;
  final String? errorInicio;

  const YanbalApp({super.key, required this.configurado, this.errorInicio});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: EstadoConexionView(
        configurado: configurado,
        errorInicio: errorInicio,
      ),
    );
  }
}
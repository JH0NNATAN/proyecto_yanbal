import 'package:flutter/material.dart';

import 'app.dart';
import 'core/config/app_config.dart';
import 'services/supabase_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  String? errorInicio;
  if (AppConfig.isConfigured) {
    try {
      await SupabaseService.initialize();
    } catch (e) {
      errorInicio = 'No se pudo inicializar Supabase: $e';
    }
  }

  runApp(YanbalApp(
    configurado: AppConfig.isConfigured,
    errorInicio: errorInicio,
  ));
}
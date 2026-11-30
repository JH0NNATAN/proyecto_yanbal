import 'package:flutter/material.dart';

import '../../controllers/conexion_controller.dart';

/// Pantalla temporal de Fase 1: muestra si hay configuración y permite
/// probar la conexión. Será reemplazada por el login en la Fase 2.
class EstadoConexionView extends StatefulWidget {
  final bool configurado;
  final String? errorInicio;

  const EstadoConexionView({
    super.key,
    required this.configurado,
    this.errorInicio,
  });

  @override
  State<EstadoConexionView> createState() => _EstadoConexionViewState();
}

class _EstadoConexionViewState extends State<EstadoConexionView> {
  final ConexionController _controller = ConexionController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Yanbal Pedidos')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: widget.configurado ? _conectado(context) : _sinConfigurar(),
      ),
    );
  }

  Widget _sinConfigurar() {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.settings_suggest_outlined, size: 64),
          SizedBox(height: 16),
          Text(
            'Configuración pendiente',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
          ),
          SizedBox(height: 12),
          Text(
            'Faltan SUPABASE_URL y SUPABASE_ANON_KEY. Crea el archivo '
            'env.json y ejecuta la app con '
            '--dart-define-from-file=env.json.',
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _conectado(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final probando = _controller.estado == EstadoConexion.probando;
        final esError = _controller.estado == EstadoConexion.error ||
            widget.errorInicio != null;
        final mensaje = widget.errorInicio ?? _controller.mensaje;

        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(Icons.cloud_outlined, size: 64),
            const SizedBox(height: 16),
            const Text(
              'Supabase configurado',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: probando ? null : _controller.probar,
              icon: probando
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.wifi_tethering),
              label: Text(probando ? 'Probando...' : 'Probar conexión'),
            ),
            if (mensaje != null) ...[
              const SizedBox(height: 16),
              Text(
                mensaje,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: esError ? Colors.red.shade700 : Colors.green.shade700,
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Muestra notificaciones locales en el dispositivo (sin push en segundo plano).
class NotificacionService {
  FlutterLocalNotificationsPlugin? _plugin;
  bool _listo = false;
  int _contador = 0;

  Future<void> inicializar() async {
    if (_listo) return;
    try {
      final plugin = FlutterLocalNotificationsPlugin();
      const android = AndroidInitializationSettings('@mipmap/ic_launcher');
      await plugin.initialize(const InitializationSettings(android: android));
      await plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
      _plugin = plugin;
      _listo = true;
    } catch (e) {
      debugPrint('No se pudieron inicializar las notificaciones: $e');
    }
  }

  Future<void> mostrar({required String titulo, required String cuerpo}) async {
    final plugin = _plugin;
    if (!_listo || plugin == null) return;

    final detalles = NotificationDetails(
      android: AndroidNotificationDetails(
        'pedidos_yanbal',
        'Pedidos y campañas',
        channelDescription: 'Avisos sobre tus pedidos y el cierre de campaña',
        importance: Importance.high,
        priority: Priority.high,
        styleInformation: BigTextStyleInformation(cuerpo),
      ),
    );
    await plugin.show(_contador++, titulo, cuerpo, detalles);
  }
}
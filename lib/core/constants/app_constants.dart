class AppConstants {
  static const String appName = 'Yanbal Pedidos';
  static const String bucketProductos = 'productos';
}

class Roles {
  static const String consultora = 'consultora';
  static const String administrador = 'administrador';
}

class EstadosPedido {
  static const String recibido = 'Recibido';
  static const String verificado = 'Verificado';
  static const String enPreparacion = 'En Preparación';
  static const String despachado = 'Despachado';

  static const List<String> todos = [
    recibido,
    verificado,
    enPreparacion,
    despachado,
  ];
}
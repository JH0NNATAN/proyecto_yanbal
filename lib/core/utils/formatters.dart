String formatoBs(double valor) => 'Bs ${valor.toStringAsFixed(2)}';

String formatoFecha(DateTime fecha) {
  final d = fecha.day.toString().padLeft(2, '0');
  final m = fecha.month.toString().padLeft(2, '0');
  return '$d/$m/${fecha.year}';
}

String formatoFechaHora(DateTime fecha) {
  final h = fecha.hour.toString().padLeft(2, '0');
  final min = fecha.minute.toString().padLeft(2, '0');
  return '${formatoFecha(fecha)} $h:$min';
}

/// Número corto de pedido a partir de su id.
String numeroPedido(String id) =>
    id.length < 8 ? id.toUpperCase() : id.substring(0, 8).toUpperCase();
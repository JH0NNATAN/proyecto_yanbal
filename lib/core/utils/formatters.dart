String formatoBs(double valor) => 'Bs ${valor.toStringAsFixed(2)}';

String formatoFecha(DateTime fecha) {
  final d = fecha.day.toString().padLeft(2, '0');
  final m = fecha.month.toString().padLeft(2, '0');
  return '$d/$m/${fecha.year}';
}
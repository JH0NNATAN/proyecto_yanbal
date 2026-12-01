import '../constants/app_constants.dart';

int indiceEstado(String estado) => EstadosPedido.todos.indexOf(estado);

/// Siguiente estado permitido, o null si ya es el último.
String? siguienteEstado(String estado) {
  final i = indiceEstado(estado);
  if (i < 0 || i >= EstadosPedido.todos.length - 1) return null;
  return EstadosPedido.todos[i + 1];
}
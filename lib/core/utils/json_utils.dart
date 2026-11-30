/// PostgREST devuelve numeric como número; por seguridad también se acepta texto.
double toDouble(dynamic value) {
  if (value is num) return value.toDouble();
  return double.parse(value.toString());
}
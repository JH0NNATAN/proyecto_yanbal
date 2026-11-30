class Validators {
  static final RegExp _correo = RegExp(
    r'^[\w.+\-]+@[A-Za-z0-9\-]+(\.[A-Za-z0-9\-]+)*\.[A-Za-z]{2,}$',
  );

  static String? correo(String? valor) {
    final texto = valor?.trim() ?? '';
    if (texto.isEmpty) return 'El correo es obligatorio';
    if (!_correo.hasMatch(texto)) return 'Ingresa un correo válido';
    return null;
  }

  static String? contrasena(String? valor) {
    if (valor == null || valor.isEmpty) return 'La contraseña es obligatoria';
    return null;
  }
}
class Validators {
  static final RegExp _correo = RegExp(
    r'^[\w.+\-]+@[A-Za-z0-9\-]+(\.[A-Za-z0-9\-]+)*\.[A-Za-z]{2,}$',
  );

  static final RegExp _nombre = RegExp(
    r"^[A-Za-zÁÉÍÓÚÜÑáéíóúüñ][A-Za-zÁÉÍÓÚÜÑáéíóúüñ .'\-]*$",
  );

  static final RegExp _celular = RegExp(r'^[67]\d{7}$');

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

  static String? nombreCliente(String? valor) {
    final texto = valor?.trim() ?? '';
    if (texto.isEmpty) return 'El nombre es obligatorio';
    if (texto.length < 3) return 'Ingresa al menos 3 caracteres';
    if (texto.length > 80) return 'Máximo 80 caracteres';
    if (!_nombre.hasMatch(texto)) {
      return 'El nombre solo puede contener letras y espacios';
    }
    return null;
  }

  /// Quita espacios, guiones, paréntesis y el prefijo +591 / 591.
  static String normalizarTelefono(String valor) {
    var t = valor.replaceAll(RegExp(r'[\s\-()]'), '');
    if (t.startsWith('+591')) {
      t = t.substring(4);
    } else if (t.startsWith('591') && t.length == 11) {
      t = t.substring(3);
    }
    return t;
  }

  static String? telefono(String? valor) {
    final texto = valor?.trim() ?? '';
    if (texto.isEmpty) return 'El teléfono es obligatorio';
    if (!_celular.hasMatch(normalizarTelefono(texto))) {
      return 'Ingresa un celular válido de 8 dígitos (empieza con 6 o 7)';
    }
    return null;
  }

  static String? direccion(String? valor) {
    if ((valor?.trim().length ?? 0) > 150) return 'Máximo 150 caracteres';
    return null;
  }

  static String? notas(String? valor) {
    if ((valor?.trim().length ?? 0) > 300) return 'Máximo 300 caracteres';
    return null;
  }

  static String? cantidad(String? valor, {required int maximo}) {
    final texto = valor?.trim() ?? '';
    if (texto.isEmpty) return 'Ingresa la cantidad';
    final n = int.tryParse(texto);
    if (n == null) return 'Ingresa un número entero';
    if (n < 1) return 'La cantidad debe ser mayor a 0';
    if (n > maximo) return 'Máximo permitido: $maximo';
    return null;
  }
} 
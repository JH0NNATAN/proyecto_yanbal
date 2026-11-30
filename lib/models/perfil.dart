import '../core/constants/app_constants.dart';

class Perfil {
  final String id;
  final String nombreCompleto;
  final String? correo;
  final String? telefono;
  final String rol;
  final bool activo;

  const Perfil({
    required this.id,
    required this.nombreCompleto,
    this.correo,
    this.telefono,
    required this.rol,
    required this.activo,
  });

  bool get esAdministrador => rol == Roles.administrador;
  bool get esConsultora => rol == Roles.consultora;

  factory Perfil.fromJson(Map<String, dynamic> json) => Perfil(
        id: json['id'] as String,
        nombreCompleto: json['nombre_completo'] as String,
        correo: json['correo'] as String?,
        telefono: json['telefono'] as String?,
        rol: json['rol'] as String,
        activo: json['activo'] as bool,
      );
}
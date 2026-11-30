class Cliente {
  final String id;
  final String consultoraId;
  final String nombreCompleto;
  final String telefono;
  final String? direccion;
  final String? notas;

  const Cliente({
    required this.id,
    required this.consultoraId,
    required this.nombreCompleto,
    required this.telefono,
    this.direccion,
    this.notas,
  });

  factory Cliente.fromJson(Map<String, dynamic> json) => Cliente(
        id: json['id'] as String,
        consultoraId: json['consultora_id'] as String,
        nombreCompleto: json['nombre_completo'] as String,
        telefono: json['telefono'] as String,
        direccion: json['direccion'] as String?,
        notas: json['notas'] as String?,
      );

  /// Datos para crear un cliente (RLS exige consultora_id = usuario actual).
  static Map<String, dynamic> toInsertJson({
    required String consultoraId,
    required String nombreCompleto,
    required String telefono,
    String? direccion,
    String? notas,
  }) =>
      {
        'consultora_id': consultoraId,
        'nombre_completo': nombreCompleto,
        'telefono': telefono,
        'direccion': direccion,
        'notas': notas,
      };
}
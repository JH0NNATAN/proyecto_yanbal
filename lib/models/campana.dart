class Campana {
  final String id;
  final String nombre;
  final DateTime fechaInicio;
  final DateTime fechaCierre;
  final bool vigente;

  const Campana({
    required this.id,
    required this.nombre,
    required this.fechaInicio,
    required this.fechaCierre,
    required this.vigente,
  });

  factory Campana.fromJson(Map<String, dynamic> json) => Campana(
        id: json['id'] as String,
        nombre: json['nombre'] as String,
        fechaInicio: DateTime.parse(json['fecha_inicio'] as String),
        fechaCierre: DateTime.parse(json['fecha_cierre'] as String),
        vigente: json['vigente'] as bool,
      );
}
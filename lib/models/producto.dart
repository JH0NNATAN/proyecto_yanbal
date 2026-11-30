import '../core/utils/json_utils.dart';

class Producto {
  final String id;
  final String campanaId;
  final String codigo;
  final String nombre;
  final String? descripcion;
  final String categoria;
  final double precio;
  final bool enPromocion;
  final double? precioPromocion;
  final int? stock; // null = sin control de stock
  final bool disponible;
  final String? imagenPath; // ruta dentro del bucket 'productos'

  const Producto({
    required this.id,
    required this.campanaId,
    required this.codigo,
    required this.nombre,
    this.descripcion,
    required this.categoria,
    required this.precio,
    required this.enPromocion,
    this.precioPromocion,
    this.stock,
    required this.disponible,
    this.imagenPath,
  });

  /// Precio informativo en pantalla; el precio real lo fija el servidor.
  double get precioVigente {
    final promo = precioPromocion;
    if (enPromocion && promo != null) return promo;
    return precio;
  }

  bool get agotado {
    final s = stock;
    return !disponible || (s != null && s <= 0);
  }

  factory Producto.fromJson(Map<String, dynamic> json) => Producto(
        id: json['id'] as String,
        campanaId: json['campana_id'] as String,
        codigo: json['codigo'] as String,
        nombre: json['nombre'] as String,
        descripcion: json['descripcion'] as String?,
        categoria: json['categoria'] as String,
        precio: toDouble(json['precio']),
        enPromocion: json['en_promocion'] as bool,
        precioPromocion: json['precio_promocion'] == null
            ? null
            : toDouble(json['precio_promocion']),
        stock: json['stock'] as int?,
        disponible: json['disponible'] as bool,
        imagenPath: json['imagen_path'] as String?,
      );
}
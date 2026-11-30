import 'package:flutter/material.dart';

class ProductoImagen extends StatelessWidget {
  final String? url;
  final double? size;
  final double radio;

  const ProductoImagen({
    super.key,
    required this.url,
    this.size,
    this.radio = 12,
  });

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final direccion = url;

    final marcador = Container(
      color: tema.colorScheme.surfaceContainerHighest,
      alignment: Alignment.center,
      child: Icon(
        Icons.image_outlined,
        color: tema.colorScheme.onSurfaceVariant,
        size: 32,
      ),
    );

    final contenido = direccion == null
        ? marcador
        : Image.network(
            direccion,
            fit: BoxFit.cover,
            loadingBuilder: (context, hijo, progreso) =>
                progreso == null ? hijo : marcador,
            errorBuilder: (context, error, pila) => marcador,
          );

    return ClipRRect(
      borderRadius: BorderRadius.circular(radio),
      child: SizedBox(width: size, height: size, child: contenido),
    );
  }
}
import 'package:flutter/material.dart';

import '../../core/utils/formatters.dart';
import '../../models/producto.dart';
import '../shared/producto_imagen.dart';

class ProductoCard extends StatelessWidget {
  final Producto producto;
  final String? imagenUrl;
  final VoidCallback onTap;

  const ProductoCard({
    super.key,
    required this.producto,
    required this.imagenUrl,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final conPromo =
        producto.enPromocion && producto.precioPromocion != null;

    return Opacity(
      opacity: producto.agotado ? 0.65 : 1,
      child: Card(
        margin: const EdgeInsets.only(bottom: 12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ProductoImagen(url: imagenUrl, size: 92),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        producto.nombre,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: tema.textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        'Código: ${producto.codigo}',
                        style: tema.textTheme.bodySmall,
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        children: [
                          Text(
                            formatoBs(producto.precioVigente),
                            style: tema.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: tema.colorScheme.primary,
                            ),
                          ),
                          if (conPromo)
                            Text(
                              formatoBs(producto.precio),
                              style: tema.textTheme.bodySmall?.copyWith(
                                decoration: TextDecoration.lineThrough,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          if (conPromo)
                            _Etiqueta(
                              texto: 'Promoción',
                              fondo: tema.colorScheme.tertiaryContainer,
                              color: tema.colorScheme.onTertiaryContainer,
                            ),
                          if (producto.agotado)
                            _Etiqueta(
                              texto: 'Agotado',
                              fondo: tema.colorScheme.errorContainer,
                              color: tema.colorScheme.onErrorContainer,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Etiqueta extends StatelessWidget {
  final String texto;
  final Color fondo;
  final Color color;

  const _Etiqueta({
    required this.texto,
    required this.fondo,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: fondo,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        texto,
        style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600),
      ),
    );
  }
}
import 'package:flutter/material.dart';

import '../../models/perfil.dart';

class PerfilCard extends StatelessWidget {
  final Perfil perfil;

  const PerfilCard({super.key, required this.perfil});

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final inicial = perfil.nombreCompleto.isNotEmpty
        ? perfil.nombreCompleto[0].toUpperCase()
        : '?';
    final rol = perfil.esAdministrador
        ? 'Personal administrativo'
        : 'Consultora de belleza';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              radius: 28,
              backgroundColor: tema.colorScheme.primary,
              child: Text(
                inicial,
                style: TextStyle(
                  fontSize: 22,
                  color: tema.colorScheme.onPrimary,
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    perfil.nombreCompleto,
                    style: tema.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  if (perfil.correo != null) Text(perfil.correo!),
                  const SizedBox(height: 8),
                  Chip(
                    label: Text(rol),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
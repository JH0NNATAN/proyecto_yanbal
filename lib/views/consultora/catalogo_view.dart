import 'package:flutter/material.dart';

import '../../controllers/catalogo_controller.dart';
import '../../controllers/pedido_cliente_controller.dart';
import '../../core/utils/formatters.dart';
import '../../services/catalogo_service.dart';
import 'producto_card.dart';
import 'producto_detalle_view.dart';

class CatalogoView extends StatefulWidget {
  /// Si se indica, el catálogo funciona en modo selección para ese pedido.
  final PedidoClienteController? pedido;

  const CatalogoView({super.key, this.pedido});

  @override
  State<CatalogoView> createState() => _CatalogoViewState();
}

class _CatalogoViewState extends State<CatalogoView> {
  late final CatalogoController _controller;
  final TextEditingController _busquedaCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _controller = CatalogoController(CatalogoService());
    _controller.cargar();
  }

  @override
  void dispose() {
    _controller.dispose();
    _busquedaCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
            appBar: AppBar(
        title: Text(
          widget.pedido == null ? 'Catálogo digital' : 'Agregar al pedido',
        ),
      ),
      body: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          return switch (_controller.estado) {
            EstadoCatalogo.cargando =>
              const Center(child: CircularProgressIndicator()),
            EstadoCatalogo.error => _mensaje(
                icono: Icons.cloud_off_outlined,
                texto: _controller.mensajeError ?? 'Ocurrió un error.',
                conReintento: true,
              ),
            EstadoCatalogo.vacio => _mensaje(
                icono: Icons.inventory_2_outlined,
                texto: _controller.mensajeVacio ?? 'No hay productos.',
                conReintento: true,
              ),
            EstadoCatalogo.listo => _contenido(context),
          };
        },
      ),
    );
  }

  Widget _mensaje({
    required IconData icono,
    required String texto,
    required bool conReintento,
  }) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Icon(icono, size: 64),
          const SizedBox(height: 16),
          Text(texto, textAlign: TextAlign.center),
          if (conReintento) ...[
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _controller.cargar,
              icon: const Icon(Icons.refresh),
              label: const Text('Reintentar'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _contenido(BuildContext context) {
    final tema = Theme.of(context);
    final campana = _controller.campana!;
    final productos = _controller.productos;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                campana.nombre,
                style: tema.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              Text(
                'Cierra el ${formatoFecha(campana.fechaCierre)}',
                style: tema.textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _busquedaCtrl,
                onChanged: (texto) {
                  _controller.buscar(texto);
                  setState(() {}); // actualiza el botón de limpiar
                },
                decoration: InputDecoration(
                  hintText: 'Buscar por nombre o código',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _busquedaCtrl.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Limpiar búsqueda',
                          icon: const Icon(Icons.close),
                          onPressed: () {
                            _busquedaCtrl.clear();
                            _controller.buscar('');
                            setState(() {});
                          },
                        ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 56,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: const Text('Todas'),
                  selected: _controller.categoriaSeleccionada == null,
                  onSelected: (_) => _controller.seleccionarCategoria(null),
                ),
              ),
              for (final categoria in _controller.categorias)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(categoria),
                    selected: _controller.categoriaSeleccionada == categoria,
                    onSelected: (_) =>
                        _controller.seleccionarCategoria(categoria),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => _controller.cargar(silencioso: true),
            child: productos.isEmpty
                ? ListView(
                    children: const [
                      SizedBox(height: 80),
                      Icon(Icons.search_off, size: 56),
                      SizedBox(height: 12),
                      Text(
                        'No se encontraron productos con esos criterios.',
                        textAlign: TextAlign.center,
                      ),
                    ],
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                    itemCount: productos.length,
                    itemBuilder: (context, indice) {
                      final producto = productos[indice];
                      final url = _controller.urlImagen(producto);
                      return ProductoCard(
                        producto: producto,
                        imagenUrl: url,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) => ProductoDetalleView(
                              producto: producto,
                              imagenUrl: url,
                              pedido: widget.pedido,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }
}
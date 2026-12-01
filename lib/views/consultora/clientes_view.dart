import 'package:flutter/material.dart';

import '../../controllers/cliente_controller.dart';
import '../../models/cliente.dart';
import '../../services/cliente_service.dart';
import 'cliente_form_view.dart';
import 'pedido_cliente_view.dart';

class ClientesView extends StatefulWidget {
  const ClientesView({super.key});

  @override
  State<ClientesView> createState() => _ClientesViewState();
}

class _ClientesViewState extends State<ClientesView> {
  late final ClienteController _controller;
  final TextEditingController _busquedaCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _controller = ClienteController(ClienteService());
    _controller.cargar();
  }

  @override
  void dispose() {
    _controller.dispose();
    _busquedaCtrl.dispose();
    super.dispose();
  }

  Future<void> _abrirFormulario([Cliente? cliente]) async {
    final guardado = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            ClienteFormView(controller: _controller, cliente: cliente),
      ),
    );
    if (guardado == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(cliente == null
              ? 'Cliente registrado correctamente'
              : 'Cliente actualizado correctamente'),
        ),
      );
    }
  }

    void _abrirPedido(Cliente cliente) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => PedidoClienteView(cliente: cliente)),
    );
  }

  Future<void> _confirmarEliminar(Cliente cliente) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar cliente'),
        content: Text('¿Eliminar a ${cliente.nombreCompleto}? '
            'Esta acción no se puede deshacer.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(
              minimumSize: const Size(96, 44),
            ),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmar != true) return;

    final error = await _controller.eliminar(cliente);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(error ?? 'Cliente eliminado')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mis clientes')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _abrirFormulario(),
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Nuevo cliente'),
      ),
      body: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          return switch (_controller.estado) {
            EstadoClientes.cargando =>
              const Center(child: CircularProgressIndicator()),
            EstadoClientes.error => _mensaje(
                Icons.cloud_off_outlined,
                _controller.mensajeError ?? 'Ocurrió un error.',
                conReintento: true,
              ),
            EstadoClientes.vacio => _mensaje(
                Icons.people_outline,
                'Aún no tienes clientes registrados.\n'
                'Toca "Nuevo cliente" para agregar el primero.',
              ),
            EstadoClientes.listo => _lista(context),
          };
        },
      ),
    );
  }

  Widget _mensaje(IconData icono, String texto, {bool conReintento = false}) {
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

  Widget _lista(BuildContext context) {
    final clientes = _controller.clientes;
    final tema = Theme.of(context);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            controller: _busquedaCtrl,
            onChanged: (texto) {
              _controller.buscar(texto);
              setState(() {});
            },
            decoration: InputDecoration(
              hintText: 'Buscar por nombre o teléfono',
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
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => _controller.cargar(silencioso: true),
            child: clientes.isEmpty
                ? ListView(
                    children: const [
                      SizedBox(height: 80),
                      Icon(Icons.search_off, size: 56),
                      SizedBox(height: 12),
                      Text(
                        'No se encontraron clientes con esa búsqueda.',
                        textAlign: TextAlign.center,
                      ),
                    ],
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 88),
                    itemCount: clientes.length,
                    itemBuilder: (context, i) {
                      final c = clientes[i];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          onTap: () => _abrirPedido(c),
                          leading: CircleAvatar(
                            backgroundColor: tema.colorScheme.primaryContainer,
                            foregroundColor:
                                tema.colorScheme.onPrimaryContainer,
                            child: Text(c.nombreCompleto[0].toUpperCase()),
                          ),
                          title: Text(c.nombreCompleto),
                          subtitle: Text(
                            c.direccion == null || c.direccion!.isEmpty
                                ? c.telefono
                                : '${c.telefono} · ${c.direccion}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: PopupMenuButton<String>(
                            onSelected: (accion) {
                              if (accion == 'editar') _abrirFormulario(c);
                              if (accion == 'eliminar') _confirmarEliminar(c);
                            },
                            itemBuilder: (context) => const [
                              PopupMenuItem(
                                value: 'editar',
                                child: Text('Editar'),
                              ),
                              PopupMenuItem(
                                value: 'eliminar',
                                child: Text('Eliminar'),
                              ),
                            ],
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
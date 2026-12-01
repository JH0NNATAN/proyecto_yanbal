import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../controllers/pedido_cliente_controller.dart';
import '../../core/utils/validators.dart';
import '../../models/producto.dart';

/// Selector de cantidad + botón para agregar un producto al pedido del cliente.
class AgregarAlPedidoBar extends StatefulWidget {
  final Producto producto;
  final PedidoClienteController pedido;

  const AgregarAlPedidoBar({
    super.key,
    required this.producto,
    required this.pedido,
  });

  @override
  State<AgregarAlPedidoBar> createState() => _AgregarAlPedidoBarState();
}

class _AgregarAlPedidoBarState extends State<AgregarAlPedidoBar> {
  final _cantidadCtrl = TextEditingController(text: '1');

  /// Mensaje completo (de validación o del servidor), mostrado a ancho completo.
  String? _error;
  bool _cantidadInvalida = false;

  int get _maximo {
    const tope = PedidoClienteController.maxPorProducto;
    final stock = widget.producto.stock;
    if (stock == null) return tope;
    return stock < tope ? stock : tope;
  }

  @override
  void dispose() {
    _cantidadCtrl.dispose();
    super.dispose();
  }

  void _limpiarError() {
    if (_error == null && !_cantidadInvalida) return;
    setState(() {
      _error = null;
      _cantidadInvalida = false;
    });
  }

  void _cambiar(int delta) {
    final actual = int.tryParse(_cantidadCtrl.text.trim()) ?? 1;
    var nuevo = actual + delta;
    if (nuevo < 1) nuevo = 1;
    if (nuevo > _maximo) nuevo = _maximo;
    setState(() {
      _cantidadCtrl.text = '$nuevo';
      _error = null;
      _cantidadInvalida = false;
    });
  }

  Future<void> _agregar() async {
    final mensaje = Validators.cantidad(_cantidadCtrl.text, maximo: _maximo);
    if (mensaje != null) {
      setState(() {
        _error = mensaje;
        _cantidadInvalida = true;
      });
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _error = null;
      _cantidadInvalida = false;
    });

    final cantidad = int.parse(_cantidadCtrl.text.trim());
    final error = await widget.pedido.agregar(widget.producto, cantidad);

    if (!mounted) return;
    if (error == null) {
      final mensajero = ScaffoldMessenger.of(context);
      Navigator.of(context).pop(true);
      mensajero.showSnackBar(
        SnackBar(content: Text('${widget.producto.nombre} agregado al pedido')),
      );
    } else {
      setState(() => _error = error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);

    OutlineInputBorder borde(double grosor) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: tema.colorScheme.error, width: grosor),
        );

    return ListenableBuilder(
      listenable: widget.pedido,
      builder: (context, _) {
        final ocupado = widget.pedido.ocupado;
        final yaTiene = widget.pedido.cantidadDe(widget.producto.id);

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pedido de ${widget.pedido.cliente.nombreCompleto}',
                  style: tema.textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
                if (yaTiene > 0)
                  Text(
                    'Ya tienes $yaTiene en este pedido',
                    style: tema.textTheme.bodySmall,
                  ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    IconButton.filledTonal(
                      tooltip: 'Disminuir',
                      onPressed: ocupado ? null : () => _cambiar(-1),
                      icon: const Icon(Icons.remove),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 76,
                      child: TextField(
                        controller: _cantidadCtrl,
                        enabled: !ocupado,
                        textAlign: TextAlign.center,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        onChanged: (_) => _limpiarError(),
                        onSubmitted: (_) => _agregar(),
                        decoration: InputDecoration(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 12,
                          ),
                          enabledBorder: _cantidadInvalida ? borde(1.5) : null,
                          focusedBorder: _cantidadInvalida ? borde(2) : null,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filledTonal(
                      tooltip: 'Aumentar',
                      onPressed: ocupado ? null : () => _cambiar(1),
                      icon: const Icon(Icons.add),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: ocupado ? null : _agregar,
                        icon: ocupado
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.add_shopping_cart),
                        label: const Text('Agregar'),
                      ),
                    ),
                  ],
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: tema.colorScheme.errorContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.error_outline,
                          color: tema.colorScheme.onErrorContainer,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _error!,
                            style: TextStyle(
                              color: tema.colorScheme.onErrorContainer,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
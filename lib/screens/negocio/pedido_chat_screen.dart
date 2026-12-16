import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../config/asistente_service.dart';
import '../../core/theme/xoloy_colors.dart';
import 'pago_pedido_screen.dart';

/// Chat con Xolito para armar un pedido de UN negocio específico (a
/// diferencia de [ChatScreen], que es el asistente general sin contexto de
/// catálogo). Usa `AsistenteService.pedirEnNegocio`, que busca en el
/// catálogo real del negocio y devuelve el carrito actualizado.
///
/// Al terminar, el pedido se puede mandar por WhatsApp: como todavía no hay
/// un teléfono guardado por negocio en el esquema, abre `wa.me` sin número
/// fijo — el navegador deja elegir a quién mandárselo.
class PedidoChatScreen extends StatefulWidget {
  const PedidoChatScreen({
    super.key,
    required this.empresaId,
    required this.nombreNegocio,
  });

  final String empresaId;
  final String nombreNegocio;

  @override
  State<PedidoChatScreen> createState() => _PedidoChatScreenState();
}

class _Turno {
  const _Turno({required this.texto, required this.esUsuario});
  final String texto;
  final bool esUsuario;
}

class _PedidoChatScreenState extends State<PedidoChatScreen> {
  final TextEditingController _controlador = TextEditingController();
  final ScrollController _scroll = ScrollController();
  final List<_Turno> _mensajes = [];
  List<ItemPedido> _carrito = [];
  double _total = 0;
  bool _cargando = false;

  @override
  void initState() {
    super.initState();
    _mensajes.add(
      _Turno(
        texto:
            '¡Hola! Soy Xolito 🐾 Cuéntame qué se te antoja de '
            '${widget.nombreNegocio} y te armo tu pedido.',
        esUsuario: false,
      ),
    );
  }

  @override
  void dispose() {
    _controlador.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _irAlFinal() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _enviar() async {
    final texto = _controlador.text.trim();
    if (texto.isEmpty || _cargando) return;

    setState(() {
      _mensajes.add(_Turno(texto: texto, esUsuario: true));
      _controlador.clear();
      _cargando = true;
    });
    _irAlFinal();

    final resultado = await AsistenteService().pedirEnNegocio(
      empresaId: widget.empresaId,
      mensaje: texto,
      carritoActual: _carrito,
    );

    setState(() {
      _cargando = false;
      if (resultado == null) {
        _mensajes.add(
          const _Turno(
            texto:
                'No pude conectar con Xolito. Revisa tu conexión e '
                'inténtalo de nuevo.',
            esUsuario: false,
          ),
        );
        return;
      }
      _mensajes.add(_Turno(texto: resultado.respuesta, esUsuario: false));
      _carrito = resultado.itemsSugeridos;
      _total = resultado.totalEstimado;
    });
    _irAlFinal();
  }

  Future<void> _enviarPorWhatsApp() async {
    final lineas = _carrito
        .map(
          (item) =>
              '• ${item.cantidad}x ${item.nombre} — \$${item.subtotal.toStringAsFixed(2)}',
        )
        .join('\n');
    final mensaje =
        'Hola, quiero hacer este pedido en ${widget.nombreNegocio}:\n\n'
        '$lineas\n\n'
        'Total estimado: \$${_total.toStringAsFixed(2)} MXN';

    final uri = Uri.parse(
      'https://wa.me/?text=${Uri.encodeComponent(mensaje)}',
    );
    final abierto = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!abierto && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo abrir WhatsApp.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;

    return Scaffold(
      backgroundColor: XoloyColors.desertBloom,
      appBar: AppBar(
        title: Row(
          children: [
            CircleAvatar(
              radius: 16,
              backgroundColor: color,
              child: const Icon(
                Icons.pets_rounded,
                color: XoloyColors.desertBloom,
                size: 18,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Xolito',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    widget.nombreNegocio,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: XoloyColors.grisXolo,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          if (_carrito.isNotEmpty)
            _ResumenPedido(
              items: _carrito,
              total: _total,
              onWhatsApp: _enviarPorWhatsApp,
              onPagar: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => PagoPedidoScreen(
                    empresaId: widget.empresaId,
                    nombreNegocio: widget.nombreNegocio,
                    items: _carrito,
                    total: _total,
                  ),
                ),
              ),
            ),
          Expanded(
            child: ListView.builder(
              controller: _scroll,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              itemCount: _mensajes.length + (_cargando ? 1 : 0),
              itemBuilder: (context, index) {
                if (index == _mensajes.length) {
                  return _burbujaEscribiendo(color);
                }
                return _burbuja(_mensajes[index], color);
              },
            ),
          ),
          _barraEntrada(color),
        ],
      ),
    );
  }

  Widget _burbuja(_Turno turno, Color color) {
    return Align(
      alignment: turno.esUsuario ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        decoration: BoxDecoration(
          color: turno.esUsuario ? color : XoloyColors.tarjetaClara,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(turno.esUsuario ? 18 : 4),
            bottomRight: Radius.circular(turno.esUsuario ? 4 : 18),
          ),
          border: turno.esUsuario
              ? null
              : Border.all(color: XoloyColors.desertLichen, width: 1),
        ),
        child: Text(
          turno.texto,
          style: TextStyle(
            color: turno.esUsuario
                ? XoloyColors.desertBloom
                : XoloyColors.textoOscuro,
            fontSize: 14,
          ),
        ),
      ),
    );
  }

  Widget _burbujaEscribiendo(Color color) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: XoloyColors.tarjetaClara,
          border: Border.all(color: XoloyColors.desertLichen, width: 1),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(18),
            topRight: Radius.circular(18),
            bottomRight: Radius.circular(18),
            bottomLeft: Radius.circular(4),
          ),
        ),
        child: SizedBox(
          width: 16,
          height: 16,
          child: CircularProgressIndicator(strokeWidth: 2, color: color),
        ),
      ),
    );
  }

  Widget _barraEntrada(Color color) {
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: XoloyColors.desertBloom,
          boxShadow: [
            BoxShadow(
              color: XoloyColors.adobeRidge.withValues(alpha: 0.1),
              blurRadius: 8,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _controlador,
                onSubmitted: (_) => _enviar(),
                textInputAction: TextInputAction.send,
                decoration: InputDecoration(
                  hintText: 'Ej. quiero 2 tacos al pastor',
                  filled: true,
                  fillColor: XoloyColors.tarjetaClara,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: _enviar,
              child: CircleAvatar(
                radius: 24,
                backgroundColor: color,
                child: const Icon(
                  Icons.send_rounded,
                  color: XoloyColors.desertBloom,
                  size: 20,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Carrito en construcción: se queda fijo arriba del chat mientras haya
/// algo en él, con el botón para mandarlo por WhatsApp.
class _ResumenPedido extends StatelessWidget {
  const _ResumenPedido({
    required this.items,
    required this.total,
    required this.onWhatsApp,
    required this.onPagar,
  });

  final List<ItemPedido> items;
  final double total;
  final VoidCallback onWhatsApp;
  final VoidCallback onPagar;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: XoloyColors.paintedMesa,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Tu pedido',
            style: TextStyle(
              color: XoloyColors.desertBloom,
              fontWeight: FontWeight.w800,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 6),
          for (final item in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${item.cantidad}x ${item.nombre}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: XoloyColors.desertBloom,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  Text(
                    '\$${item.subtotal.toStringAsFixed(2)}',
                    style: const TextStyle(
                      color: XoloyColors.desertBloom,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 6),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Total',
                  style: TextStyle(
                    color: XoloyColors.sunbakedClay,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                '\$${total.toStringAsFixed(2)} MXN',
                style: const TextStyle(
                  color: XoloyColors.sunbakedClay,
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: onPagar,
              style: ElevatedButton.styleFrom(
                backgroundColor: XoloyColors.canyonRust,
                foregroundColor: XoloyColors.desertBloom,
                minimumSize: const Size(64, 44),
              ),
              icon: const Icon(Icons.qr_code_rounded, size: 18),
              label: const Text('Pagar con CoDi'),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: onWhatsApp,
              style: OutlinedButton.styleFrom(
                foregroundColor: XoloyColors.desertBloom,
                side: const BorderSide(
                  color: XoloyColors.desertBloom,
                  width: 1.5,
                ),
                minimumSize: const Size(64, 44),
              ),
              icon: const Icon(Icons.chat_outlined, size: 18),
              label: const Text('O enviar por WhatsApp'),
            ),
          ),
        ],
      ),
    );
  }
}

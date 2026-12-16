import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../config/asistente_service.dart';
import '../../config/pagos_service.dart';
import '../../core/theme/xoloy_colors.dart';
import '../../core/widgets/pago_confirmado.dart';

/// Cobro real con CoDi/Pey para un pedido armado en [PedidoChatScreen]:
/// genera el QR contra el backend (que llama a la API real de Pey — esto
/// mueve dinero de verdad si alguien lo paga) y hace polling del estado
/// hasta que el webhook de Pey confirme el pago.
class PagoPedidoScreen extends StatefulWidget {
  const PagoPedidoScreen({
    super.key,
    required this.empresaId,
    required this.nombreNegocio,
    required this.items,
    required this.total,
    this.origen = 'web',
  });

  final String empresaId;
  final String nombreNegocio;
  final List<ItemPedido> items;
  final double total;

  /// 'web' (cliente pidiendo) o 'pos' (negocio cobrando en el momento).
  final String origen;

  @override
  State<PagoPedidoScreen> createState() => _PagoPedidoScreenState();
}

enum _Estado { generando, esperando, pagado, error }

class _PagoPedidoScreenState extends State<PagoPedidoScreen> {
  _Estado _estado = _Estado.generando;
  ResultadoQr? _resultado;
  String? _mensajeError;
  Timer? _temporizador;

  @override
  void initState() {
    super.initState();
    _generarQr();
  }

  @override
  void dispose() {
    _temporizador?.cancel();
    super.dispose();
  }

  Future<void> _generarQr() async {
    setState(() {
      _estado = _Estado.generando;
      _mensajeError = null;
    });

    if (!PagosService().estaConfigurado) {
      setState(() {
        _estado = _Estado.error;
        _mensajeError =
            'El cobro no está disponible en este entorno '
            '(falta ASISTENTE_API_URL).';
      });
      return;
    }

    final resultado = await PagosService().generarQr(
      empresaId: widget.empresaId,
      items: widget.items
          .map(
            (item) => {
              'productoId': item.productoId,
              'cantidad': item.cantidad,
            },
          )
          .toList(),
      concepto: 'Pedido en ${widget.nombreNegocio}',
      origen: widget.origen,
    );

    if (!mounted) return;

    if (resultado == null) {
      setState(() {
        _estado = _Estado.error;
        _mensajeError =
            'No se pudo generar el QR de cobro. Revisa tu '
            'conexión e inténtalo de nuevo.';
      });
      return;
    }

    setState(() {
      _resultado = resultado;
      _estado = _Estado.esperando;
    });
    _empezarPolling(resultado.pedidoId);
  }

  void _empezarPolling(String pedidoId) {
    _temporizador?.cancel();
    _temporizador = Timer.periodic(const Duration(seconds: 3), (_) async {
      final estado = await PagosService().consultarEstado(pedidoId);
      if (!mounted || estado == null) return;
      if (estado.pagado) {
        _temporizador?.cancel();
        setState(() => _estado = _Estado.pagado);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: XoloyColors.desertBloom,
      appBar: AppBar(title: const Text('Cobro CoDi')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: _contenido(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _contenido() {
    switch (_estado) {
      case _Estado.generando:
        return const _Cargando(texto: 'Generando tu QR de cobro...');
      case _Estado.error:
        return _ErrorCobro(mensaje: _mensajeError!, onReintentar: _generarQr);
      case _Estado.pagado:
        return PagoConfirmado(
          monto: _resultado!.montoMxn,
          folio: _resultado!.numRef ?? _resultado!.codiQrId,
        );
      case _Estado.esperando:
        return _QrPedido(
          resultado: _resultado!,
          nombreNegocio: widget.nombreNegocio,
        );
    }
  }
}

class _Cargando extends StatelessWidget {
  const _Cargando({required this.texto});
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const CircularProgressIndicator(color: XoloyColors.canyonRust),
        const SizedBox(height: 16),
        Text(texto, style: const TextStyle(color: XoloyColors.textoOscuro)),
      ],
    );
  }
}

class _ErrorCobro extends StatelessWidget {
  const _ErrorCobro({required this.mensaje, required this.onReintentar});
  final String mensaje;
  final VoidCallback onReintentar;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(
          Icons.error_outline,
          color: XoloyColors.canyonRust,
          size: 40,
        ),
        const SizedBox(height: 12),
        Text(
          mensaje,
          textAlign: TextAlign.center,
          style: const TextStyle(color: XoloyColors.textoOscuro),
        ),
        const SizedBox(height: 16),
        ElevatedButton(
          onPressed: onReintentar,
          child: const Text('Reintentar'),
        ),
      ],
    );
  }
}

class _QrPedido extends StatelessWidget {
  const _QrPedido({required this.resultado, required this.nombreNegocio});

  final ResultadoQr resultado;
  final String nombreNegocio;

  /// El payload exacto que devuelve Pey no está confirmado sin probarlo
  /// contra la API real, así que se maneja por tipo: imagen por URL, imagen
  /// en base64, o texto/payload que se dibuja localmente con qr_flutter.
  Widget _imagenQr() {
    final qr = resultado.qr;
    if (qr is String && qr.isNotEmpty) {
      if (qr.startsWith('http')) {
        return Image.network(qr, width: 220, height: 220, fit: BoxFit.contain);
      }
      if (qr.startsWith('data:image')) {
        final base64Parte = qr.split(',').last;
        try {
          return Image.memory(
            base64Decode(base64Parte),
            width: 220,
            height: 220,
          );
        } catch (_) {
          // Sigue al QR dibujado localmente si el base64 no decodifica.
        }
      }
      return QrImageView(data: qr, size: 220);
    }
    // Forma desconocida (null, mapa, etc.): no se puede dibujar, se deja el
    // folio visible para cobrar/verificar manualmente en el panel de Pey.
    return Container(
      width: 220,
      height: 220,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: XoloyColors.desertLichen,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Text(
          'No se pudo dibujar el QR. Folio: ${resultado.codiQrId}',
          textAlign: TextAlign.center,
          style: const TextStyle(color: XoloyColors.grisXolo, fontSize: 13),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          nombreNegocio,
          style: const TextStyle(
            color: XoloyColors.paintedMesa,
            fontWeight: FontWeight.w800,
            fontSize: 18,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          formatearPesos(resultado.montoMxn),
          style: const TextStyle(
            color: XoloyColors.canyonRust,
            fontWeight: FontWeight.w900,
            fontSize: 32,
          ),
        ),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: XoloyColors.tarjetaClara,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: XoloyColors.adobeRidge, width: 2),
          ),
          child: _imagenQr(),
        ),
        const SizedBox(height: 20),
        const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: XoloyColors.sagebrush,
              ),
            ),
            SizedBox(width: 10),
            Text(
              'Esperando confirmación de pago...',
              style: TextStyle(color: XoloyColors.grisXolo),
            ),
          ],
        ),
        if (resultado.numRef != null) ...[
          const SizedBox(height: 10),
          Text(
            'Referencia: ${resultado.numRef}',
            style: const TextStyle(color: XoloyColors.grisXolo, fontSize: 12),
          ),
        ],
      ],
    );
  }
}

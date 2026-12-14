import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/modo_provider.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/xoloy_colors.dart';
import '../../core/widgets/pago_confirmado.dart';
import '../../core/widgets/pago_rechazado.dart';

/// Demo navegable de cobros CoDi / Pey.
///
/// No hay cobro real ni llamadas de red: el monto se escribe (o se elige de
/// los rápidos), el adelanto pide el ID del usuario y los dos botones simulan
/// el resultado que mostrarían los widgets de comprobante y rechazo. El folio
/// y la fecha se generan en el momento, como haría la terminal.
class PagosScreen extends ConsumerStatefulWidget {
  const PagosScreen({super.key});

  @override
  ConsumerState<PagosScreen> createState() => _PagosScreenState();
}

enum _Resultado { aprobado, rechazado }

class _PagosScreenState extends ConsumerState<PagosScreen> {
  static const List<int> _montosRapidos = [50, 120, 250, 500];

  final _montoController = TextEditingController();
  final _idUsuarioController = TextEditingController();
  final _montoFoco = FocusNode();
  final _idFoco = FocusNode();

  bool _esAdelanto = false;
  _Resultado? _resultado;
  double _montoSimulado = 0;
  String _folioSimulado = '';
  String _fechaSimulada = '';

  @override
  void dispose() {
    _montoController.dispose();
    _idUsuarioController.dispose();
    _montoFoco.dispose();
    _idFoco.dispose();
    super.dispose();
  }

  /// Acepta "1,250.50" y "1250"; null si no es un monto positivo.
  double? _leerMonto() {
    final texto = _montoController.text.trim().replaceAll(',', '');
    final valor = double.tryParse(texto);
    if (valor == null || valor <= 0) return null;
    return valor;
  }

  /// Folio local de demostración: no viaja a ningún servidor.
  String _folioNuevo() {
    final marca = DateTime.now().millisecondsSinceEpoch.toString();
    return 'codi_${marca.substring(marca.length - 8)}';
  }

  /// Fecha legible sin `intl`: dd/mm/aaaa · hh:mm.
  String _fechaAhora() {
    final ahora = DateTime.now();
    String dos(int valor) => valor.toString().padLeft(2, '0');
    return '${dos(ahora.day)}/${dos(ahora.month)}/${ahora.year} '
        '· ${dos(ahora.hour)}:${dos(ahora.minute)}';
  }

  void _avisar(String mensaje) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(mensaje),
        backgroundColor: XoloyColors.canyonRust,
      ),
    );
  }

  void _simularAprobado() {
    final monto = _leerMonto();
    if (monto == null) {
      _montoFoco.requestFocus();
      _avisar('Escribe un monto mayor a cero.');
      return;
    }

    // Un adelanto sin ID no se puede verificar; se muestra el caso real en vez
    // de aprobar algo que nadie puede comprobar.
    if (_esAdelanto && _idUsuarioController.text.trim().isEmpty) {
      setState(() => _resultado = _Resultado.rechazado);
      return;
    }

    setState(() {
      _resultado = _Resultado.aprobado;
      _montoSimulado = monto;
      _folioSimulado = _folioNuevo();
      _fechaSimulada = _fechaAhora();
    });
  }

  void _simularRechazado() {
    setState(() {
      _resultado = _Resultado.rechazado;
      _montoSimulado = _leerMonto() ?? 0;
    });
  }

  String get _detalleRechazo {
    final id = _idUsuarioController.text.trim();
    if (_esAdelanto) {
      return id.isEmpty
          ? 'El adelanto necesita el ID del usuario que lo hizo. '
              'No se hizo ningún cargo.'
          : 'Revisa que el monto y el ID "$id" correspondan al mismo '
              'adelanto. No se hizo ningún cargo.';
    }
    return 'Pey no confirmó el cobro. Intenta de nuevo con el mismo monto. '
        'No se hizo ningún cargo.';
  }

  void _reintentar() {
    setState(() => _resultado = null);
    _montoFoco.requestFocus();
  }

  void _revisar() {
    setState(() => _resultado = null);
    if (_esAdelanto) {
      _idFoco.requestFocus();
    } else {
      _montoFoco.requestFocus();
    }
    _avisar('Ajusta el monto o el ID del usuario y vuelve a simular.');
  }

  void _volverAlInicio() {
    final esTienda = ref.read(modoTiendaProvider);
    Navigator.pushReplacementNamed(
      context,
      esTienda ? AppRoutes.homeTienda : AppRoutes.homeUsuario,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: XoloyColors.desertBloom,
      appBar: AppBar(title: const Text('Cobros y pagos')),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _AvisoSimulacion(),
                  const SizedBox(height: 16),
                  _formulario(),
                  if (_resultado != null) ...[
                    const SizedBox(height: 20),
                    _resultado == _Resultado.aprobado
                        ? PagoConfirmado(
                            monto: _montoSimulado,
                            folio: _folioSimulado,
                            fecha: _fechaSimulada,
                            esAdelanto: _esAdelanto,
                            idUsuario: _idUsuarioController.text.trim(),
                          )
                        : PagoRechazado(
                            motivo: 'El monto o el ID del usuario no '
                                'coincide con lo acordado.',
                            detalle: _detalleRechazo,
                            onReintentar: _reintentar,
                            onRevisar: _revisar,
                          ),
                  ],
                  const SizedBox(height: 24),
                  OutlinedButton.icon(
                    onPressed: _volverAlInicio,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(64, 52),
                    ),
                    icon: const Icon(Icons.home_outlined, size: 20),
                    label: const Text('Volver al inicio'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _formulario() {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
      decoration: BoxDecoration(
        color: XoloyColors.tarjetaClara,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: XoloyColors.adobeRidge, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Cobro de prueba',
            style: TextStyle(
              color: XoloyColors.paintedMesa,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _montoController,
            focusNode: _montoFoco,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Monto a cobrar',
              hintText: 'ej. 120.50',
              prefixText: '\$ ',
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final monto in _montosRapidos)
                OutlinedButton(
                  onPressed: () =>
                      setState(() => _montoController.text = '$monto'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(64, 52),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                  child: Text('\$$monto'),
                ),
            ],
          ),
          const SizedBox(height: 6),
          CheckboxListTile(
            value: _esAdelanto,
            onChanged: (valor) =>
                setState(() => _esAdelanto = valor ?? false),
            contentPadding: EdgeInsets.zero,
            visualDensity: VisualDensity.compact,
            controlAffinity: ListTileControlAffinity.leading,
            title: const Text(
              'Es un adelanto',
              style: TextStyle(
                color: XoloyColors.textoOscuro,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
            subtitle: const Text(
              'Se verifica con el ID del usuario.',
              style: TextStyle(color: XoloyColors.grisXolo, fontSize: 13),
            ),
          ),
          if (_esAdelanto) ...[
            const SizedBox(height: 6),
            TextField(
              controller: _idUsuarioController,
              focusNode: _idFoco,
              decoration: const InputDecoration(
                labelText: 'ID del usuario que adelantó',
                hintText: 'ej. u_1724...',
              ),
            ),
          ],
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 10,
            children: [
              ElevatedButton.icon(
                onPressed: _simularAprobado,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(64, 52),
                ),
                icon: const Icon(Icons.check_rounded, size: 20),
                label: const Text('Simular pago aprobado'),
              ),
              OutlinedButton.icon(
                onPressed: _simularRechazado,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(64, 52),
                  foregroundColor: XoloyColors.canyonRust,
                  side: const BorderSide(
                    color: XoloyColors.canyonRust,
                    width: 1.5,
                  ),
                ),
                icon: const Icon(Icons.close_rounded, size: 20),
                label: const Text('Simular pago rechazado'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Recordatorio honesto: aquí no se mueve dinero.
class _AvisoSimulacion extends StatelessWidget {
  const _AvisoSimulacion();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: XoloyColors.sunbakedClay.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: XoloyColors.sunbakedClay,
          width: 1.5,
        ),
      ),
      child: const Row(
        children: [
          Icon(
            Icons.science_outlined,
            size: 20,
            color: XoloyColors.canyonRust,
          ),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Simulación: no se cobra nada y no se contacta a Pey.',
              style: TextStyle(
                color: XoloyColors.textoOscuro,
                fontSize: 13,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

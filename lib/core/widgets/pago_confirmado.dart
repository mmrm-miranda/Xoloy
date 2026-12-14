/*
From Uiverse.io by Pawelitto - https://uiverse.io/Pawelitto/rare-otter-49
MIT License, Copyright (c) Pawelitto (Paweł Pietras)
*/
import 'package:flutter/material.dart';

import '../theme/xoloy_colors.dart';

/// Formatea un monto como pesos mexicanos con separador de miles y dos
/// decimales: `1250` → `$1,250.00`.
///
/// Se hace a mano porque `intl` no está en `pubspec.yaml` y la app no añade
/// dependencias por un formato. Redondea a centavos y acepta montos negativos.
String formatearPesos(num monto) {
  final negativo = monto < 0;
  final centavosTotales = (monto.abs() * 100).round();
  final enteros = (centavosTotales ~/ 100).toString();
  final centavos = (centavosTotales % 100).toString().padLeft(2, '0');

  final conMiles = StringBuffer();
  for (var i = 0; i < enteros.length; i++) {
    if (i > 0 && (enteros.length - i) % 3 == 0) conMiles.write(',');
    conMiles.write(enteros[i]);
  }

  return '${negativo ? '-' : ''}\$$conMiles.$centavos';
}

/// Comprobante de pago aprobado, con una entrada en tres tiempos: cae la
/// tarjeta, se imprime el comprobante y aparece el monto con el check.
///
/// La animación corre una sola vez (1.2 s) y se salta al estado final si el
/// sistema pide reducir el movimiento. Al terminar, el título se anuncia como
/// región viva con el monto.
class PagoConfirmado extends StatefulWidget {
  const PagoConfirmado({
    super.key,
    required this.monto,
    required this.folio,
    this.fecha,
    this.esAdelanto = false,
    this.idUsuario,
  });

  /// Monto cobrado, en pesos.
  final num monto;

  /// Folio del cobro (CoDi / Pey).
  final String folio;

  /// Fecha ya formateada, por ejemplo "12/12/2026 · 18:40".
  final String? fecha;

  /// Si el cobro corresponde a un adelanto verificado con ID de usuario.
  final bool esAdelanto;

  /// ID del usuario que adelantó; solo se muestra con [esAdelanto].
  final String? idUsuario;

  @override
  State<PagoConfirmado> createState() => _PagoConfirmadoState();
}

class _PagoConfirmadoState extends State<PagoConfirmado>
    with SingleTickerProviderStateMixin {
  static const Duration _duracion = Duration(milliseconds: 1200);

  late final AnimationController _control;

  /// 0.00–0.20: cae la tarjeta.
  late final Animation<double> _entrada;

  /// 0.14–0.58: se imprime el comprobante (alto).
  late final Animation<double> _impresion;

  /// 0.52–0.74: aparece el monto.
  late final Animation<double> _monto;

  /// 0.70–0.92: rebota el check de confirmación.
  late final Animation<double> _check;

  bool _arrancado = false;
  bool _terminado = false;

  @override
  void initState() {
    super.initState();
    _control = AnimationController(vsync: this, duration: _duracion)
      ..addStatusListener((estado) {
        if (estado == AnimationStatus.completed && mounted) {
          setState(() => _terminado = true);
        }
      });

    _entrada = CurvedAnimation(
      parent: _control,
      curve: const Interval(0, 0.20, curve: Curves.easeOut),
    );
    _impresion = CurvedAnimation(
      parent: _control,
      curve: const Interval(0.14, 0.58, curve: Curves.easeInOutCubic),
    );
    _monto = CurvedAnimation(
      parent: _control,
      curve: const Interval(0.52, 0.74, curve: Curves.easeOut),
    );
    _check = CurvedAnimation(
      parent: _control,
      curve: const Interval(0.70, 0.92, curve: Curves.easeOutBack),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_arrancado) return;
    _arrancado = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _control.value = 1;
      _terminado = true;
    } else {
      _control.forward();
    }
  }

  @override
  void dispose() {
    _control.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _control,
      builder: (context, _) {
        return Opacity(
          opacity: _entrada.value,
          child: Transform.translate(
            offset: Offset(0, 18 * (1 - _entrada.value)),
            child: _tarjeta(),
          ),
        );
      },
    );
  }

  Widget _tarjeta() {
    return Container(
      decoration: BoxDecoration(
        color: XoloyColors.tarjetaClara,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: XoloyColors.adobeRidge, width: 2),
        boxShadow: [
          BoxShadow(
            color: XoloyColors.adobeRidge.withValues(alpha: 0.4),
            offset: const Offset(0, 6),
            blurRadius: 0,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _banda(),
          // La boca de la impresora: la franja de donde sale el comprobante.
          Container(
            height: 3,
            color: XoloyColors.adobeRidge.withValues(alpha: 0.35),
          ),
          ClipRect(
            child: Align(
              alignment: Alignment.topCenter,
              heightFactor: _impresion.value,
              child: _comprobante(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _banda() {
    final entradaCheck = _check.value.clamp(0.0, 1.0);
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
      decoration: const BoxDecoration(
        color: XoloyColors.sagebrush,
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      child: Row(
        children: [
          Semantics(
            liveRegion: _terminado,
            label: 'Pago confirmado por ${formatearPesos(widget.monto)}',
            excludeSemantics: true,
            child: const Text(
              'Pago confirmado',
              style: TextStyle(
                color: XoloyColors.desertBloom,
                fontSize: 20,
                fontWeight: FontWeight.w800,
                height: 1.1,
              ),
            ),
          ),
          const Spacer(),
          Transform.scale(
            scale: 0.6 + 0.4 * entradaCheck,
            child: Container(
              width: 40,
              height: 40,
              decoration: const BoxDecoration(
                color: XoloyColors.desertBloom,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.check_rounded,
                size: 26,
                color: XoloyColors.sagebrush.withValues(
                  alpha: 0.35 + 0.65 * entradaCheck,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _comprobante() {
    return Container(
      // Fondo cálido: se lee como papel, no como otra tarjeta blanca.
      color: XoloyColors.desertBloom,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Text(
                'Comprobante CoDi',
                style: TextStyle(
                  color: XoloyColors.paintedMesa,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              Flexible(
                child: Text(
                  widget.folio,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    color: XoloyColors.grisXolo,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Opacity(
            opacity: _monto.value,
            child: Transform.scale(
              scale: 0.92 + 0.08 * _monto.value,
              alignment: Alignment.centerLeft,
              child: Text(
                formatearPesos(widget.monto),
                style: const TextStyle(
                  color: XoloyColors.paintedMesa,
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  height: 1.1,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          const _Perforado(),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(
                Icons.verified_user_outlined,
                size: 16,
                color: XoloyColors.sagebrush,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Pagado con CoDi · sin comisión',
                  style: TextStyle(
                    color: XoloyColors.textoOscuro,
                    fontSize: 13,
                    height: 1.3,
                  ),
                ),
              ),
              if (widget.fecha != null)
                Text(
                  widget.fecha!,
                  style: const TextStyle(
                    color: XoloyColors.grisXolo,
                    fontSize: 13,
                  ),
                ),
            ],
          ),
          if (widget.esAdelanto) ...[
            const SizedBox(height: 6),
            Text(
              widget.idUsuario == null || widget.idUsuario!.isEmpty
                  ? 'Adelanto verificado en este dispositivo'
                  : 'Adelanto verificado · ID ${widget.idUsuario}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: XoloyColors.canyonRust,
                fontSize: 13,
                fontWeight: FontWeight.w600,
                height: 1.3,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Línea de perforación del comprobante: guiones parejos sin `LayoutBuilder`.
class _Perforado extends StatelessWidget {
  const _Perforado();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < 18; i++)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Container(
                height: 1.5,
                color: XoloyColors.adobeRidge.withValues(alpha: 0.35),
              ),
            ),
          ),
      ],
    );
  }
}

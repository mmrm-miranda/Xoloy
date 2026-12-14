/*
From Uiverse.io by chase2k25 - https://chase2k25/great-duck-50
MIT License, Copyright (c) Admin12121 & chase2k25 (chandu.exe)
*/
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/xoloy_colors.dart';

/// Pago rechazado con un único gesto de sacudida (620 ms): la tarjeta tiembla
/// una vez, se recompone y deja el motivo a la vista. No se repite ni hace
/// bucle; con "reducir movimiento" aparece ya quieta.
///
/// El motivo lo pone quien lo usa: aquí no se inventa el caso, solo se explica
/// con claridad y se ofrecen las salidas ([onReintentar], [onRevisar]).
class PagoRechazado extends StatefulWidget {
  const PagoRechazado({
    super.key,
    required this.motivo,
    this.detalle,
    this.onReintentar,
    this.onRevisar,
  });

  /// Qué pasó, en una frase concreta ("El monto o el ID del usuario no
  /// coincide con lo acordado").
  final String motivo;

  /// Contexto adicional: folio, cantidad esperada, qué revisar.
  final String? detalle;

  /// Vuelve al formulario para corregir y simular de nuevo.
  final VoidCallback? onReintentar;

  /// Lleva al dato que hay que corregir (monto o ID de usuario).
  final VoidCallback? onRevisar;

  @override
  State<PagoRechazado> createState() => _PagoRechazadoState();
}

class _PagoRechazadoState extends State<PagoRechazado>
    with SingleTickerProviderStateMixin {
  static const Duration _duracion = Duration(milliseconds: 620);

  late final AnimationController _control;
  late final Animation<double> _entrada;

  /// Oscilación de la sacudida: va de 0 a 1 una sola vez.
  late final Animation<double> _sacudida;

  bool _arrancado = false;

  @override
  void initState() {
    super.initState();
    _control = AnimationController(vsync: this, duration: _duracion);
    _entrada = CurvedAnimation(
      parent: _control,
      curve: const Interval(0, 0.35, curve: Curves.easeOut),
    );
    _sacudida = CurvedAnimation(
      parent: _control,
      curve: const Interval(0.12, 0.78),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_arrancado) return;
    _arrancado = true;
    _control.value = MediaQuery.disableAnimationsOf(context) ? 1 : 0;
    if (MediaQuery.disableAnimationsOf(context)) return;
    _control.forward();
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
        final t = _sacudida.value;
        // Tres vaivenes con amortiguación: termina en cero y no se repite.
        final desplazamiento = t == 0
            ? 0.0
            : math.sin(t * math.pi * 6) * 12 * (1 - t);

        return Opacity(
          opacity: _entrada.value,
          child: Transform.translate(
            offset: Offset(desplazamiento, 12 * (1 - _entrada.value)),
            child: _tarjeta(),
          ),
        );
      },
    );
  }

  Widget _tarjeta() {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      decoration: BoxDecoration(
        color: XoloyColors.desertBloom,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: XoloyColors.canyonRust, width: 2),
        boxShadow: [
          BoxShadow(
            color: XoloyColors.canyonRust.withValues(alpha: 0.28),
            offset: const Offset(0, 6),
            blurRadius: 0,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // El ícono es el que tiembla primero: el ojo entiende el
              // rechazo antes de leer el texto.
              Container(
                width: 48,
                height: 48,
                decoration: const BoxDecoration(
                  color: XoloyColors.sunbakedClay,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.price_change_outlined,
                  color: XoloyColors.canyonRust,
                  size: 26,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Pago no completado',
                      style: TextStyle(
                        color: XoloyColors.paintedMesa,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        widget.motivo,
                        style: const TextStyle(
                          color: XoloyColors.canyonRust,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          height: 1.3,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (widget.detalle != null) ...[
            const SizedBox(height: 12),
            Text(
              widget.detalle!,
              style: const TextStyle(
                color: XoloyColors.textoOscuro,
                fontSize: 14,
                height: 1.4,
              ),
            ),
          ],
          if (widget.onReintentar != null || widget.onRevisar != null) ...[
            const SizedBox(height: 16),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                if (widget.onReintentar != null)
                  ElevatedButton(
                    onPressed: widget.onReintentar,
                    // El tema define Size.fromHeight(52) (ancho infinito).
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(64, 52),
                    ),
                    child: const Text('Reintentar'),
                  ),
                if (widget.onRevisar != null)
                  OutlinedButton(
                    onPressed: widget.onRevisar,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(64, 52),
                    ),
                    child: const Text('Revisar datos'),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

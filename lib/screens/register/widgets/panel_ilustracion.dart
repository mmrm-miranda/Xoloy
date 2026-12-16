import 'package:flutter/material.dart';
import '../../../core/theme/xoloy_colors.dart';

/// Panel de ilustración del registro en panel dividido.
///
/// En pantalla ancha es el gran panel blanco de la izquierda, recortado con un
/// borde derecho ondulado para que parezca una mancha orgánica sobre el fondo
/// de la pantalla. En pantalla angosta se apila arriba como una banda compacta
/// con las esquinas inferiores redondeadas.
class PanelIlustracion extends StatelessWidget {
  /// Ruta del asset: cambia con el modo (alebrije del usuario o kawaii de la
  /// tienda).
  final String asset;

  /// Nombre corto del modo, p. ej. "Usuario".
  final String titulo;

  /// Texto del modo, reutilizado del selector anterior.
  final String descripcion;

  /// Ícono de respaldo si el asset no carga.
  final IconData iconoRespaldo;

  /// true = banda compacta para pantallas angostas.
  final bool compacto;

  const PanelIlustracion({
    super.key,
    required this.asset,
    required this.titulo,
    required this.descripcion,
    required this.iconoRespaldo,
    this.compacto = false,
  });

  @override
  Widget build(BuildContext context) {
    if (compacto) {
      return _BandaCompacta(
        asset: asset,
        titulo: titulo,
        descripcion: descripcion,
        iconoRespaldo: iconoRespaldo,
      );
    }
    // Versión de panel completo: solo donde el alto está acotado (fila del
    // panel dividido), porque mide el alto disponible.
    return _PanelAncho(
      asset: asset,
      titulo: titulo,
      descripcion: descripcion,
      iconoRespaldo: iconoRespaldo,
    );
  }
}

// ── Versión de pantalla ancha ──────────────────────────────────────────────────
class _PanelAncho extends StatelessWidget {
  final String asset;
  final String titulo;
  final String descripcion;
  final IconData iconoRespaldo;

  const _PanelAncho({
    required this.asset,
    required this.titulo,
    required this.descripcion,
    required this.iconoRespaldo,
  });

  @override
  Widget build(BuildContext context) {
    return ClipPath(
      clipper: const _BordeDerechoOndulado(),
      child: Container(
        width: double.infinity,
        height: double.infinity,
        color: XoloyColors.tarjetaClara,
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 40),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: _ManchaIlustracion(
                      asset: asset,
                      iconoRespaldo: iconoRespaldo,
                      tamano: 260,
                    ),
                  ),
                  const SizedBox(height: 28),
                  Text(
                    titulo,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: XoloyColors.textoOscuro,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    descripcion,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 16,
                      color: XoloyColors.adobeRidge,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Versión compacta (pantalla angosta) ───────────────────────────────────────
class _BandaCompacta extends StatelessWidget {
  final String asset;
  final String titulo;
  final String descripcion;
  final IconData iconoRespaldo;

  const _BandaCompacta({
    required this.asset,
    required this.titulo,
    required this.descripcion,
    required this.iconoRespaldo,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 156,
      padding: const EdgeInsets.fromLTRB(20, 12, 24, 12),
      decoration: const BoxDecoration(
        color: XoloyColors.tarjetaClara,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Row(
        children: [
          _ManchaIlustracion(
            asset: asset,
            iconoRespaldo: iconoRespaldo,
            tamano: 104,
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: XoloyColors.textoOscuro,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  descripcion,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    color: XoloyColors.adobeRidge,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Mancha de fondo con la ilustración ────────────────────────────────────────
class _ManchaIlustracion extends StatelessWidget {
  final String asset;
  final IconData iconoRespaldo;
  final double tamano;

  const _ManchaIlustracion({
    required this.asset,
    required this.iconoRespaldo,
    required this.tamano,
  });

  @override
  Widget build(BuildContext context) {
    final lado = tamano * 0.76;
    return Container(
      width: tamano,
      height: tamano,
      decoration: BoxDecoration(
        color: XoloyColors.desertOasis.withValues(alpha: 0.45),
        shape: BoxShape.circle,
      ),
      child: Center(
        // Fundido corto al cambiar de modo: la ilustración acompaña al switch.
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          transitionBuilder: (hijo, anim) =>
              FadeTransition(opacity: anim, child: hijo),
          child: Image.asset(
            asset,
            key: ValueKey(asset),
            width: lado,
            height: lado,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => Icon(
              iconoRespaldo,
              size: lado * 0.6,
              color: XoloyColors.paintedMesa,
            ),
          ),
        ),
      ),
    );
  }
}

// ── Borde derecho ondulado ────────────────────────────────────────────────────
/// Recorta el panel con una curva orgánica en el lado derecho en lugar de una
/// línea recta. La curva nunca pasa del ancho del panel, así que no pinta
/// fuera de su caja.
class _BordeDerechoOndulado extends CustomClipper<Path> {
  const _BordeDerechoOndulado();

  /// Amplitud de la onda: cuánto entra la curva hacia la izquierda.
  static const double _onda = 34;

  @override
  Path getClip(Size size) {
    final ancho = size.width;
    final alto = size.height;
    final adentro = ancho - _onda;

    return Path()
      ..moveTo(0, 0)
      ..lineTo(adentro, 0)
      // Sale hacia la derecha y se queda pegada al borde.
      ..cubicTo(ancho, alto * 0.12, ancho, alto * 0.24, ancho, alto * 0.33)
      // Regresa hacia adentro.
      ..cubicTo(ancho, alto * 0.45, adentro, alto * 0.55, adentro, alto * 0.66)
      // Vuelve a salir hasta la esquina inferior.
      ..cubicTo(adentro, alto * 0.78, ancho, alto * 0.88, ancho, alto)
      ..lineTo(0, alto)
      ..close();
  }

  @override
  bool shouldReclip(covariant _BordeDerechoOndulado viejoClipper) => false;
}

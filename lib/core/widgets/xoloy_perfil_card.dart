/*
From Uiverse.io by Praashoo7 - https://uiverse.io/Praashoo7/black-lizard-62
MIT License, Copyright (c) Praashoo7 (Prashant)
*/
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/xoloy_colors.dart';

/// Tarjeta de perfil con giro 3D: el frente muestra la identidad y el modo;
/// el reverso, el código de referencia y su detalle.
///
/// Interacción: con mouse se gira al pasar por encima y vuelve al salir; el
/// toque y el teclado (Tab + Enter/Espacio) la giran y la vuelven a girar.
/// En una pantalla táctil no hay hover, así que el toque manda.
///
/// Las dos caras comparten la misma caja (altura escalada con la letra) para
/// que el giro no cambie el tamaño de la tarjeta. El texto principal nunca se
/// encoge: solo el código de referencia largo pasa por `FittedBox`.
class XoloyPerfilCard extends StatefulWidget {
  const XoloyPerfilCard({
    super.key,
    required this.nombre,
    required this.subtitulo,
    required this.folio,
    required this.etiquetaModo,
    required this.referencia,
    required this.detalleReverso,
    this.categoria,
    this.avatarAsset,
    this.esTienda = false,
  });

  /// Nombre de la persona o del negocio.
  final String nombre;

  /// Teléfono, tipo de comercio u otra línea corta de identidad.
  final String subtitulo;

  /// Folio local con el que se guardaron pedidos, reseñas o cobros.
  final String folio;

  /// Modo activo, sin la palabra "Modo": "Usuario" o "Tienda (POS)".
  final String etiquetaModo;

  /// Código de verificación del reverso (largo: se adapta al ancho).
  final String referencia;

  /// Texto del reverso: qué respalda ese código.
  final String detalleReverso;

  /// Línea extra del frente (categoría del negocio o resumen corto).
  final String? categoria;

  /// Retrato del perfil. Si falta, se usa un ícono.
  final String? avatarAsset;

  /// Ajusta el ícono de respaldo y la etiqueta del frente.
  final bool esTienda;

  @override
  State<XoloyPerfilCard> createState() => _XoloyPerfilCardState();
}

class _XoloyPerfilCardState extends State<XoloyPerfilCard>
    with SingleTickerProviderStateMixin {
  /// Giro completo (media vuelta) de una cara a la otra.
  static const Duration _duracionGiro = Duration(milliseconds: 520);

  /// Alto base de la tarjeta; se escala con el tamaño de letra del sistema.
  static const double _altoBase = 300;

  /// Segundo tono de la marca: el teal profundo del degradado del frente.
  static const Color _tealProfundo = Color(0xFF2A3B3C);

  late final AnimationController _control;
  late final Animation<double> _giro;

  /// Estado pedido por el usuario (true = reverso). Se usa para el texto
  /// accesible y para que un segundo toque sepa hacia dónde girar.
  bool _objetivo = false;
  bool _enfocado = false;

  @override
  void initState() {
    super.initState();
    _control = AnimationController(vsync: this, duration: _duracionGiro);
    _giro = CurvedAnimation(parent: _control, curve: Curves.easeInOutCubic);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Con "reducir movimiento" activo el giro se salta al estado final.
    if (MediaQuery.disableAnimationsOf(context)) {
      _control.value = _objetivo ? 1 : 0;
    }
  }

  @override
  void dispose() {
    _control.dispose();
    super.dispose();
  }

  void _girarA(bool alDorso) {
    if (_objetivo == alDorso) return;
    setState(() => _objetivo = alDorso);
    if (MediaQuery.disableAnimationsOf(context)) {
      _control.value = alDorso ? 1 : 0;
    } else if (alDorso) {
      _control.forward();
    } else {
      _control.reverse();
    }
  }

  void _alternar() => _girarA(!_objetivo);

  @override
  Widget build(BuildContext context) {
    final alto = MediaQuery.textScalerOf(context).scale(_altoBase);

    return Semantics(
      container: true,
      button: true,
      expanded: _objetivo,
      hint: _objetivo
          ? 'Muestra el frente de la tarjeta'
          : 'Muestra el código de referencia de la tarjeta',
      child: MouseRegion(
        onEnter: (_) => _girarA(true),
        onExit: (_) => _girarA(false),
        cursor: SystemMouseCursors.click,
        child: SizedBox(
          height: alto,
          child: AnimatedBuilder(
            animation: _giro,
            builder: (context, _) {
              final avance = _giro.value;
              final alDorso = avance >= 0.5;
              final angulo = math.pi * avance;

              return Stack(
                children: [
                  Positioned.fill(
                    child: _Cara(
                      visible: !alDorso,
                      angulo: angulo,
                      child: _frente(),
                    ),
                  ),
                  Positioned.fill(
                    child: _Cara(
                      visible: alDorso,
                      angulo: angulo - math.pi,
                      child: _reverso(),
                    ),
                  ),
                  // Toda la tarjeta es el objetivo táctil.
                  Positioned.fill(
                    child: Material(
                      type: MaterialType.transparency,
                      child: InkWell(
                        onTap: _alternar,
                        onFocusChange: (enfocado) =>
                            setState(() => _enfocado = enfocado),
                        borderRadius: BorderRadius.circular(20),
                        focusColor: XoloyColors.sunbakedClay.withValues(
                          alpha: 0.14,
                        ),
                      ),
                    ),
                  ),
                  if (_enfocado)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: XoloyColors.sunbakedClay,
                              width: 3,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _frente() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
      decoration: _decoracionFrente(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Avatar(
                asset: widget.avatarAsset,
                esTienda: widget.esTienda,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.nombre,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: XoloyColors.desertBloom,
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.subtitulo,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: XoloyColors.desertOasis,
                        fontSize: 16,
                        height: 1.2,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              const Text(
                'Xoloy',
                style: TextStyle(
                  color: XoloyColors.sunbakedClay,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.4,
                ),
              ),
            ],
          ),
          const Spacer(),
          _Dato(etiqueta: 'Folio', valor: widget.folio),
          if (widget.categoria != null)
            _Dato(etiqueta: 'Categoría', valor: widget.categoria!),
          _Dato(etiqueta: 'Modo', valor: widget.etiquetaModo),
          const Spacer(),
          Row(
            children: [
              const Icon(
                Icons.payments_outlined,
                size: 18,
                color: XoloyColors.sunbakedClay,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Cobros CoDi sin comisión con Pey',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: XoloyColors.desertOasis,
                    fontSize: 13,
                    height: 1.2,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _reverso() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      decoration: _decoracionReverso(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'Xoloy',
                style: TextStyle(
                  color: XoloyColors.desertOasis,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.4,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: XoloyColors.sagebrush,
                    width: 1.5,
                  ),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.verified_rounded,
                      size: 14,
                      color: XoloyColors.sagebrush,
                    ),
                    SizedBox(width: 5),
                    Text(
                      'Verificado',
                      style: TextStyle(
                        color: XoloyColors.desertBloom,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Spacer(),
          const Text(
            'Código de referencia',
            style: TextStyle(
              color: XoloyColors.desertOasis,
              fontSize: 13,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 6),
          // Único texto que se adapta al ancho: el folio puede ser largo y
          // las caras tienen alto fijo.
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              widget.referencia,
              maxLines: 1,
              style: const TextStyle(
                color: XoloyColors.desertBloom,
                fontSize: 22,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            widget.detalleReverso,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: XoloyColors.desertBloom.withValues(alpha: 0.86),
              fontSize: 14,
              height: 1.35,
            ),
          ),
          const Spacer(),
          const Row(
            children: [
              Icon(
                Icons.sync_rounded,
                size: 16,
                color: XoloyColors.desertOasis,
              ),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Gira la tarjeta para volver',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: XoloyColors.desertOasis,
                    fontSize: 13,
                    height: 1.2,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Frente: degradado de la marca con borde de adobe y sombra dura.
  BoxDecoration _decoracionFrente() {
    return BoxDecoration(
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: XoloyColors.adobeRidge, width: 2),
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [XoloyColors.paintedMesa, _tealProfundo],
      ),
      boxShadow: [
        BoxShadow(
          color: XoloyColors.adobeRidge.withValues(alpha: 0.45),
          offset: const Offset(0, 6),
          blurRadius: 0,
        ),
      ],
    );
  }

  /// Reverso: un tono más profundo y el acento cálido en el borde de arriba.
  BoxDecoration _decoracionReverso() {
    return BoxDecoration(
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: XoloyColors.adobeRidge, width: 2),
      gradient: const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [_tealProfundo, XoloyColors.paintedMesa],
      ),
      boxShadow: [
        BoxShadow(
          color: XoloyColors.adobeRidge.withValues(alpha: 0.45),
          offset: const Offset(0, 6),
          blurRadius: 0,
        ),
      ],
    );
  }
}

/// Una cara del giro: solo la visible se pinta y se anuncia.
class _Cara extends StatelessWidget {
  final bool visible;
  final double angulo;
  final Widget child;

  const _Cara({
    required this.visible,
    required this.angulo,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      excluding: !visible,
      child: IgnorePointer(
        ignoring: !visible,
        child: Opacity(
          opacity: visible ? 1 : 0,
          child: Transform(
            alignment: Alignment.center,
            // La perspectiva hace que el giro se lea como una tarjeta y no
            // como un simple espejo horizontal.
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.001)
              ..rotateY(angulo),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Fila de dato: la etiqueta en 13px y el valor en 16px, sin cajas ni
/// mayúsculas para no competir con el nombre.
class _Dato extends StatelessWidget {
  final String etiqueta;
  final String valor;

  const _Dato({required this.etiqueta, required this.valor});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: '$etiqueta  ',
              style: const TextStyle(
                color: XoloyColors.desertOasis,
                fontSize: 13,
                height: 1.4,
              ),
            ),
            TextSpan(
              text: valor,
              style: const TextStyle(
                color: XoloyColors.desertBloom,
                fontSize: 16,
                fontWeight: FontWeight.w600,
                height: 1.4,
              ),
            ),
          ],
        ),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

/// Retrato redondo del perfil, con el trazo cálido de la marca.
class _Avatar extends StatelessWidget {
  final String? asset;
  final bool esTienda;

  const _Avatar({this.asset, required this.esTienda});

  @override
  Widget build(BuildContext context) {
    final respaldo = Icon(
      esTienda ? Icons.storefront_rounded : Icons.person_rounded,
      color: XoloyColors.desertBloom,
      size: 28,
    );

    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: XoloyColors.sunbakedClay, width: 2),
      ),
      child: ClipOval(
        child: asset == null
            ? ColoredBox(
                color: XoloyColors.paintedMesa,
                child: Center(child: respaldo),
              )
            : Image.asset(
                asset!,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => ColoredBox(
                  color: XoloyColors.paintedMesa,
                  child: Center(child: respaldo),
                ),
              ),
      ),
    );
  }
}

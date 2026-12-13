/*
From Uiverse.io by VD232004 - https://uiverse.io/VD232004/orange-cougar-84
MIT License, Copyright (c) 2023 - Vipul Dalal
*/
import 'package:flutter/material.dart';
import '../theme/xoloy_colors.dart';

/// Tarjeta destacada inspirada en el diseño de Uiverse (VD232004) y
/// adaptada a la paleta Xoloy: esquinas de 20px, borde adobeRidge que
/// pasa a canyonRust al hover y al focus de teclado, sombra cálida que
/// se intensifica al activarse y un único botón píldora inferior que
/// se desliza desde el borde inferior al interactuar.
class XoloyCard extends StatefulWidget {
  final String imagePath;
  final String title;
  final String description;
  final String buttonLabel;
  final VoidCallback onTap;
  final Color? bgColor;

  const XoloyCard({
    super.key,
    required this.imagePath,
    required this.title,
    required this.description,
    required this.buttonLabel,
    required this.onTap,
    this.bgColor,
  });

  @override
  State<XoloyCard> createState() => _XoloyCardState();
}

class _XoloyCardState extends State<XoloyCard> {
  bool _hovered = false;
  bool _focused = false;
  bool _buttonFocused = false;
  bool _pressed = false;

  /// Activo con hover de mouse, foco de teclado (tarjeta o botón) o toque.
  bool get _activo => _hovered || _focused || _buttonFocused || _pressed;

  @override
  Widget build(BuildContext context) {
    final bg = widget.bgColor ?? XoloyColors.desertBloom;
    final activo = _activo;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: SystemMouseCursors.click,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: activo ? XoloyColors.canyonRust : XoloyColors.adobeRidge,
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: XoloyColors.canyonRust.withValues(alpha: activo ? 0.40 : 0.12),
              blurRadius: activo ? 20 : 10,
              offset: Offset(0, activo ? 8 : 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: widget.onTap,
              onTapDown: (_) => setState(() => _pressed = true),
              onTapUp: (_) => setState(() => _pressed = false),
              onTapCancel: () => setState(() => _pressed = false),
              onFocusChange: (f) => setState(() => _focused = f),
              borderRadius: BorderRadius.circular(18),
              highlightColor: XoloyColors.canyonRust.withValues(alpha: 0.08),
              splashColor: XoloyColors.canyonRust.withValues(alpha: 0.14),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Ilustración superior
                  AspectRatio(
                    aspectRatio: 16 / 9,
                    child: Image.asset(
                      widget.imagePath,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        color: XoloyColors.desertLichen,
                        child: const Center(
                          child: Icon(Icons.image_outlined, size: 40, color: XoloyColors.adobeRidge),
                        ),
                      ),
                    ),
                  ),
                  // Título y descripción
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.title,
                          style: const TextStyle(
                            color: XoloyColors.paintedMesa,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            height: 1.2,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          widget.description,
                          style: const TextStyle(
                            color: XoloyColors.textoOscuro,
                            fontSize: 15,
                            height: 1.4,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  // Zona reservada del botón: se desliza desde el borde inferior
                  ClipRect(
                    child: AnimatedSlide(
                      offset: activo ? Offset.zero : const Offset(0, 1),
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                        child: _BotonPildora(
                          label: widget.buttonLabel,
                          onTap: widget.onTap,
                          onFocusChange: (f) => setState(() => _buttonFocused = f),
                        ),
                      ),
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

/// Único botón de la tarjeta: píldora canyonRust con texto desertBloom.
class _BotonPildora extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final ValueChanged<bool> onFocusChange;

  const _BotonPildora({
    required this.label,
    required this.onTap,
    required this.onFocusChange,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: XoloyColors.canyonRust,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(30),
        child: InkWell(
          onTap: onTap,
          onFocusChange: onFocusChange,
          borderRadius: BorderRadius.circular(30),
          splashColor: XoloyColors.desertBloom.withValues(alpha: 0.25),
          highlightColor: XoloyColors.desertBloom.withValues(alpha: 0.15),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: XoloyColors.desertBloom,
                fontSize: 15,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.3,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

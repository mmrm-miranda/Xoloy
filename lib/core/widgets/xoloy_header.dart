import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../theme/xoloy_colors.dart';
import '../providers/accesibilidad_provider.dart';
import '../providers/modo_provider.dart';

/// Barra superior de Xoloy: logo + marca a la izquierda; control de
/// letra grande (Aa) y perfil a la derecha, pegados al borde derecho.
/// El avatar respeta el modo ([modoTiendaProvider]): perfil de vendedor en
/// Modo Tienda y de usuario en Modo Usuario.
///
/// Padding derecho generoso y objetivos táctiles de 48px para que nada
/// quede cortado. El cambio de modo vive en el footer, no aquí.
class XoloyHeader extends ConsumerWidget {
  final VoidCallback onPerfilTap;

  /// Etiqueta corta junto a la marca, para señalar el modo ("Modo POS" en
  /// Modo Tienda). No es un control: el cambio de modo vive en el footer.
  /// Se oculta en pantallas angostas para no empujar la marca al corte.
  final String? subtitulo;

  const XoloyHeader({super.key, required this.onPerfilTap, this.subtitulo});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final letraGrande = ref.watch(letraGrandeProvider);
    final esTienda = ref.watch(modoTiendaProvider);
    final esAncho = MediaQuery.of(context).size.width >= 720;
    final paddingH = esAncho ? 32.0 : 16.0;

    return Container(
      color: XoloyColors.paintedMesa,
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 16,
        bottom: 16,
        left: paddingH,
        right: paddingH,
      ),
      child: Row(
        children: [
          // ── Logo + título ────────────────────────────────────────────────
          Image.asset(
            'assets/icono_xolo.png',
            width: 44,
            height: 44,
            errorBuilder: (_, _, _) => Image.asset(
              'assets/icono_base.webp',
              width: 44,
              height: 44,
              errorBuilder: (_, _, _) => const Icon(
                Icons.storefront,
                color: XoloyColors.desertBloom,
                size: 40,
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Expanded (y no Flexible + Spacer) ocupa toda la cuota que le
          // toca: así no queda espacio sin repartir al final de la fila y
          // los controles de la derecha quedan pegados al borde.
          Expanded(
            // Ancho real de la marca, no MediaQuery: en tests MediaQuery vale
            // 800 fijo y la píldora aparecería en un lienzo de 375px.
            child: LayoutBuilder(
              builder: (context, hueco) => Row(
                children: [
                  const Flexible(
                    child: Text(
                      'Xoloy',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: XoloyColors.desertBloom,
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  // La píldora se esconde cuando no hay hueco de sobra (móvil):
                  // ahí empujaría "Xoloy" al corte.
                  if (subtitulo != null && hueco.maxWidth >= 280) ...[
                    const SizedBox(width: 10),
                    _EtiquetaModo(texto: subtitulo!),
                  ],
                ],
              ),
            ),
          ),

          // ── Accesibilidad: Letra Grande (área táctil ≥48px) ──────────────
          Tooltip(
            message: letraGrande ? 'Vista normal' : 'Letra grande',
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => ref.read(letraGrandeProvider.notifier).toggle(),
                borderRadius: BorderRadius.circular(26),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: letraGrande
                          ? XoloyColors.sunbakedClay
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(26),
                      border: Border.all(
                        color: letraGrande
                            ? XoloyColors.sunbakedClay
                            : XoloyColors.desertBloom.withValues(alpha: 0.5),
                        width: 1.5,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.text_fields_rounded,
                          size: 20,
                          color: letraGrande
                              ? XoloyColors.paintedMesa
                              : XoloyColors.desertBloom,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          letraGrande ? 'A+' : 'Aa',
                          style: TextStyle(
                            color: letraGrande
                                ? XoloyColors.paintedMesa
                                : XoloyColors.desertBloom,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),

          // ── Avatar / perfil (48×48) ──────────────────────────────────────
          Tooltip(
            message: 'Mi perfil',
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onPerfilTap,
                borderRadius: BorderRadius.circular(30),
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: XoloyColors.sunbakedClay,
                      width: 2,
                    ),
                  ),
                  child: ClipOval(
                    child: Image.asset(
                      esTienda
                          ? 'assets/perfil_vendedor.jpeg'
                          : 'assets/perfil_usuario.jpeg',
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const Icon(
                        Icons.person_outline,
                        color: XoloyColors.desertBloom,
                        size: 30,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Píldora del modo activo ("Modo POS"): refuerza dónde está parado el
/// usuario sin añadir un control ni repetir el cambio de modo del footer.
class _EtiquetaModo extends StatelessWidget {
  final String texto;

  const _EtiquetaModo({required this.texto});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: XoloyColors.sunbakedClay.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: XoloyColors.sunbakedClay.withValues(alpha: 0.65),
          width: 1,
        ),
      ),
      child: Text(
        texto,
        maxLines: 1,
        style: const TextStyle(
          color: XoloyColors.sunbakedClay,
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}

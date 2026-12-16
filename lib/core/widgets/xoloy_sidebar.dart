import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../theme/xoloy_colors.dart';
import '../providers/accesibilidad_provider.dart';
import 'xoloy_avatar.dart';

/// Navegación vertical para pantallas anchas (≥1100px): junta en una sola
/// columna fija a la izquierda lo que en móvil vive separado arriba
/// ([XoloyHeader]) y abajo ([XoloyFooter]) — marca, avatar y accesos —
/// siguiendo el patrón de sidebar de apps de escritorio.
///
/// Por debajo de 1100px las pantallas siguen usando [XoloyHeader] +
/// [XoloyFooter]: ese rango ya tiene resuelta la pila para móvil/tablet y
/// un sidebar fijo ahí comería demasiado ancho de pantalla.
class XoloySidebar extends ConsumerWidget {
  final bool esTienda;
  final VoidCallback onPerfilTap;

  /// Abre el mapa de negocios. Solo aplica en Modo Usuario: en Modo Tienda
  /// no hace falta (el negocio no necesita ubicar otros negocios) y el
  /// ítem no se pinta.
  final VoidCallback? onMapa;

  final VoidCallback onCambiarModo;

  /// Abre "Cerca de ti" tal como lo ve un cliente. Solo en Modo Tienda: le
  /// sirve al negocio para revisar cómo se ve desde la perspectiva de
  /// usuario. Si es null, el ítem no se pinta.
  final VoidCallback? onVerComoCliente;

  /// Secciones propias de la pantalla (hoy solo Modo Tienda: Almacén,
  /// Entregas, Adelantos, Agenda, Ventas), pintadas entre "Cambiar modo" y
  /// el resto. Vacía en Modo Usuario.
  final List<SeccionSidebarItem> secciones;

  const XoloySidebar({
    super.key,
    required this.esTienda,
    required this.onPerfilTap,
    required this.onCambiarModo,
    this.onMapa,
    this.onVerComoCliente,
    this.secciones = const [],
  });

  /// Ancho fijo de la columna, igual en todas las pantallas que la usan.
  static const double ancho = 252;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final letraGrande = ref.watch(letraGrandeProvider);

    return Container(
      width: ancho,
      color: XoloyColors.paintedMesa,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── Marca + avatar en la esquina ─────────────────────────────
              Row(
                children: [
                  Image.asset(
                    'assets/icono_xolo.png',
                    width: 36,
                    height: 36,
                    errorBuilder: (_, _, _) => const Icon(
                      Icons.storefront_rounded,
                      color: XoloyColors.desertBloom,
                      size: 32,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Xoloy',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: XoloyColors.desertBloom,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                  XoloyAvatar(onTap: onPerfilTap, tamano: 40),
                ],
              ),
              if (esTienda) ...[
                const SizedBox(height: 12),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: _EtiquetaModo(texto: 'Modo POS'),
                ),
              ],

              const SizedBox(height: 36),

              // ── Navegación ─────────────────────────────────────────────
              _ItemSidebar(
                icon: esTienda ? Icons.person_outline : Icons.storefront_outlined,
                label: esTienda ? 'Cambiar a Usuario' : 'Cambiar a Tienda',
                onTap: onCambiarModo,
              ),
              if (onMapa != null) ...[
                const SizedBox(height: 4),
                _ItemSidebar(
                  icon: Icons.map_outlined,
                  label: 'Mapa',
                  onTap: onMapa!,
                ),
              ],
              if (onVerComoCliente != null) ...[
                const SizedBox(height: 4),
                _ItemSidebar(
                  icon: Icons.visibility_outlined,
                  label: 'Ver como cliente',
                  tooltip: 'Cerca de ti, tal como lo ve un cliente',
                  onTap: onVerComoCliente!,
                ),
              ],

              if (secciones.isNotEmpty) ...[
                const SizedBox(height: 20),
                Container(
                  height: 1,
                  color: XoloyColors.desertBloom.withValues(alpha: 0.18),
                ),
                const SizedBox(height: 12),
                for (final seccion in secciones) ...[
                  _ItemSidebar(
                    icon: seccion.icon,
                    label: seccion.label,
                    activo: seccion.activo,
                    onTap: seccion.onTap,
                  ),
                  const SizedBox(height: 4),
                ],
              ],

              const Spacer(),

              // ── Accesibilidad + aviso ─────────────────────────────────
              _ItemSidebar(
                icon: Icons.text_fields_rounded,
                label: letraGrande ? 'Letra normal' : 'Letra grande',
                // Mismo mensaje que el toggle "Aa" del header horizontal,
                // para que accesibilidad/tests no dependan de qué chrome
                // esté activo.
                tooltip: letraGrande ? 'Vista normal' : 'Letra grande',
                activo: letraGrande,
                onTap: () => ref.read(letraGrandeProvider.notifier).toggle(),
              ),
              const SizedBox(height: 16),
              Container(
                height: 1,
                color: XoloyColors.desertBloom.withValues(alpha: 0.18),
              ),
              const SizedBox(height: 16),
              const Text(
                'Cobros CoDi sin comisión con Pey',
                style: TextStyle(
                  color: XoloyColors.desertOasis,
                  fontSize: 13,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Una sección propia de la pantalla (p. ej. Almacén, Ventas) pintada como
/// ítem más del [XoloySidebar], con el mismo estilo que el resto de la
/// navegación.
class SeccionSidebarItem {
  final IconData icon;
  final String label;
  final bool activo;
  final VoidCallback onTap;

  const SeccionSidebarItem({
    required this.icon,
    required this.label,
    required this.activo,
    required this.onTap,
  });
}

/// Fila de navegación del sidebar: ícono + etiqueta, con InkWell redondeado.
class _ItemSidebar extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool activo;

  /// Mensaje del [Tooltip]; si es null, usa [label] (ya visible en la fila,
  /// pero el tooltip sigue siendo útil en hover y para accesibilidad).
  final String? tooltip;

  const _ItemSidebar({
    required this.icon,
    required this.label,
    required this.onTap,
    this.activo = false,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip ?? label,
      child: Material(
        color: activo
            ? XoloyColors.sunbakedClay.withValues(alpha: 0.18)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            child: Row(
              children: [
                Icon(icon, size: 20, color: XoloyColors.desertBloom),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: XoloyColors.desertBloom,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Píldora del modo activo ("Modo POS"); igual a la del header horizontal.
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

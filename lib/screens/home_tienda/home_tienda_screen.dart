import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/xoloy_colors.dart';
import '../../core/providers/accesibilidad_provider.dart';
import '../../core/providers/modo_provider.dart';
import '../../core/router/app_router.dart';
import '../../core/widgets/xoloy_footer.dart';
import '../../core/widgets/xoloy_header.dart';

/// Inicio en Modo Tienda: resumen del día, módulos del negocio y el acceso a
/// las reseñas, todo dentro de una sola pantalla (el scroll es solo respaldo).
///
/// Igual que la pantalla de Usuario, el alto se resuelve con un
/// [SliverFillRemaining]: con contenido corto el bloque se reparte el hueco y
/// el footer queda al fondo; con más contenido el sliver cede y la pantalla
/// desplaza.
///
/// El ancho y el alto reales se leen del [LayoutBuilder] de la pantalla (no de
/// MediaQuery, que en tests no refleja el lienzo). El alto elige un [_Tramo]
/// de tamaños, para que en monitores grandes el contenido llene la pantalla en
/// vez de quedar como islas con aire muerto.
class HomeTiendaScreen extends ConsumerStatefulWidget {
  const HomeTiendaScreen({super.key});

  @override
  ConsumerState<HomeTiendaScreen> createState() => _HomeTiendaScreenState();
}

class _HomeTiendaScreenState extends ConsumerState<HomeTiendaScreen> {
  @override
  Widget build(BuildContext context) {
    final letraGrande = ref.watch(letraGrandeProvider);

    return Scaffold(
      backgroundColor: XoloyColors.desertBloom,
      // El control "Aa" del header escala la letra, igual que en Usuario.
      body: MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(getTextScale(letraGrande))),
        child: Column(
          children: [
            // ── Header unificado (mismo que Usuario) ───────────────────────
            XoloyHeader(
              subtitulo: 'Modo POS',
              onPerfilTap: () => Navigator.pushNamed(context, AppRoutes.login),
            ),

            // ── Contenido + footer al final ────────────────────────────────
            Expanded(
              child: LayoutBuilder(
                builder: (context, limits) {
                  // Cortes por ancho real: 3 columnas de módulos desde 1000
                  // (2 filas, cabe en 768 de alto), 2 desde 660 y una sola en
                  // móvil.
                  final ancho = limits.maxWidth;
                  final columnas = ancho >= 1000 ? 3 : (ancho >= 660 ? 2 : 1);
                  final enFilas = ancho >= 720;

                  // Tramos por alto real del cuerpo: el bloque crece con la
                  // pantalla en vez de dejar el aire en los márgenes.
                  final tramo = _Tramo.porAlto(limits.maxHeight);

                  return CustomScrollView(
                    physics: const BouncingScrollPhysics(),
                    slivers: [
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: _Cuerpo(columnas: columnas, tramo: tramo),
                            ),
                            XoloyFooter(
                              // El ancho real lo decide el LayoutBuilder:
                              // MediaQuery puede no coincidir con el cuerpo
                              // (en tests viene de la ventana, no del lienzo).
                              esAncho: enFilas,
                              ancho: ancho,
                              esTienda: true,
                              onCambiarModo: () {
                                ref
                                    .read(modoTiendaProvider.notifier)
                                    .setUsuario();
                                Navigator.pushReplacementNamed(
                                  context,
                                  AppRoutes.homeUsuario,
                                );
                              },
                              onMapa: () =>
                                  Navigator.pushNamed(context, AppRoutes.mapa),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),

      // ── FAB Cobrar / QR ───────────────────────────────────────────────────
      // La franja inferior del footer (72px) le deja libre el hueco, igual
      // que en la pantalla de Usuario.
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.pushNamed(context, AppRoutes.pagos),
        backgroundColor: XoloyColors.canyonRust,
        foregroundColor: XoloyColors.desertBloom,
        elevation: 4,
        icon: const Icon(Icons.qr_code_rounded),
        label: const Text(
          'Cobrar / QR',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
//  TRAMOS DE TAMAÑO POR ALTO
// ════════════════════════════════════════════════════════════════════════════

/// Tamaños del bloque según el alto real disponible. Tres tramos bastan: uno
/// apretado para 1366x768 (donde no puede sobrar ni un píxel), uno intermedio
/// para 1440x900 y uno amplio para 1920x1080 y más.
class _Tramo {
  /// Alto de cada tarjeta de módulo.
  final double altoModulo;

  /// Lado de la caja de la ilustración (dibujo + colchón).
  final double cajaIcono;

  /// Tamaño del icono de respaldo si falta el asset.
  final double iconoInterno;

  /// Cuerpo de letra del título "Módulos".
  final double fuenteSeccion;

  /// Cuerpo de letra del nombre del módulo.
  final double fuenteNombre;

  /// Cuerpo de letra del descriptor del módulo.
  final double fuenteDesc;

  /// Relleno vertical interior de la tarjeta de módulo.
  final double padModuloV;

  /// Relleno horizontal interior de la tarjeta de módulo.
  final double padModuloH;

  /// Separación entre la ilustración y el texto del módulo.
  final double huecoIcono;

  /// Relleno vertical de la tarjeta de resumen.
  final double padResumenV;

  /// Relleno horizontal de la tarjeta de resumen.
  final double padResumenH;

  /// Tamaño de los iconos del resumen.
  final double iconoResumen;

  /// Cuerpo de letra de las cifras del resumen.
  final double fuenteValor;

  /// Cuerpo de letra de las etiquetas del resumen.
  final double fuenteEtiqueta;

  /// Alto de los divisores del resumen.
  final double altoDivisor;

  /// Separación vertical entre las secciones del bloque.
  final double gap;

  const _Tramo({
    required this.altoModulo,
    required this.cajaIcono,
    required this.iconoInterno,
    required this.fuenteSeccion,
    required this.fuenteNombre,
    required this.fuenteDesc,
    required this.padModuloV,
    required this.padModuloH,
    required this.huecoIcono,
    required this.padResumenV,
    required this.padResumenH,
    required this.iconoResumen,
    required this.fuenteValor,
    required this.fuenteEtiqueta,
    required this.altoDivisor,
    required this.gap,
  });

  /// 1366x768 y móvil: el mismo alto que ya cabía sin scroll.
  static const normal = _Tramo(
    altoModulo: 96,
    cajaIcono: 56,
    iconoInterno: 30,
    fuenteSeccion: 20,
    fuenteNombre: 15,
    fuenteDesc: 12.5,
    padModuloV: 10,
    padModuloH: 14,
    huecoIcono: 14,
    padResumenV: 16,
    padResumenH: 20,
    iconoResumen: 22,
    fuenteValor: 19,
    fuenteEtiqueta: 12.5,
    altoDivisor: 44,
    gap: 24,
  );

  /// 1440x900: más aire sin acercarse al límite de 768.
  static const mediano = _Tramo(
    altoModulo: 150,
    cajaIcono: 88,
    iconoInterno: 44,
    fuenteSeccion: 24,
    fuenteNombre: 17.5,
    fuenteDesc: 13.5,
    padModuloV: 14,
    padModuloH: 18,
    huecoIcono: 18,
    padResumenV: 22,
    padResumenH: 26,
    iconoResumen: 26,
    fuenteValor: 22,
    fuenteEtiqueta: 13.5,
    altoDivisor: 48,
    gap: 34,
  );

  /// 1920x1080 y más: el bloque llena el alto y los iconos tienen presencia.
  static const grande = _Tramo(
    altoModulo: 210,
    cajaIcono: 128,
    iconoInterno: 64,
    fuenteSeccion: 28,
    fuenteNombre: 21,
    fuenteDesc: 15.5,
    padModuloV: 16,
    padModuloH: 22,
    huecoIcono: 22,
    padResumenV: 30,
    padResumenH: 32,
    iconoResumen: 30,
    fuenteValor: 26,
    fuenteEtiqueta: 15,
    altoDivisor: 52,
    gap: 44,
  );

  static _Tramo porAlto(double alto) {
    if (alto >= 950) return grande;
    if (alto >= 780) return mediano;
    return normal;
  }
}

// ════════════════════════════════════════════════════════════════════════════
//  CUERPO: resumen, módulos y reseñas
// ════════════════════════════════════════════════════════════════════════════

/// Agrupa las secciones en un bloque centrado en el alto disponible.
/// `mainAxisSize.min` es a propósito: el bloque mide lo que mide su contenido
/// y queda centrado, sin repartir huecos enormes entre secciones.
class _Cuerpo extends StatelessWidget {
  final int columnas;
  final _Tramo tramo;
  const _Cuerpo({required this.columnas, required this.tramo});

  @override
  Widget build(BuildContext context) {
    final paddingH = columnas >= 2 ? 36.0 : 20.0;

    return Padding(
      // Vertical contenido a propósito: a 1366x768 el alto es justo y unos
      // píxeles de más obligan a desplazar la pantalla.
      padding: EdgeInsets.fromLTRB(paddingH, 12, paddingH, 12),
      child: Center(
        // 1640 y no 1360: a 1920 dejaba ~280px muertos por lado.
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1640),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _ResumenDia(tramo: tramo),
              SizedBox(height: tramo.gap),
              _SeccionModulos(columnas: columnas, tramo: tramo),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Resumen del día ──────────────────────────────────────────────────────────

class _ResumenDia extends StatelessWidget {
  final _Tramo tramo;
  const _ResumenDia({required this.tramo});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: tramo.padResumenH,
        vertical: tramo.padResumenV,
      ),
      decoration: BoxDecoration(
        color: XoloyColors.paintedMesa,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: XoloyColors.adobeRidge, width: 1.5),
      ),
      child: Row(
        children: [
          Expanded(
            child: _StatItem(
              tramo: tramo,
              label: 'Ventas hoy',
              value: '\$0.00',
              icon: Icons.trending_up_rounded,
            ),
          ),
          _Divisor(alto: tramo.altoDivisor),
          Expanded(
            child: _StatItem(
              tramo: tramo,
              label: 'Cobros',
              value: '0',
              icon: Icons.receipt_long_rounded,
            ),
          ),
          _Divisor(alto: tramo.altoDivisor),
          Expanded(
            child: _StatItem(
              tramo: tramo,
              label: 'Corte',
              value: 'Pendiente',
              icon: Icons.access_time_rounded,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final _Tramo tramo;
  final String label;
  final String value;
  final IconData icon;
  const _StatItem({
    required this.tramo,
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: XoloyColors.sunbakedClay, size: tramo.iconoResumen),
        const SizedBox(height: 6),
        // FittedBox: el valor nunca desborda ni con letra grande.
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: TextStyle(
              color: XoloyColors.desertBloom,
              fontSize: tramo.fuenteValor,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            color: XoloyColors.desertOasis,
            fontSize: tramo.fuenteEtiqueta,
          ),
        ),
      ],
    );
  }
}

class _Divisor extends StatelessWidget {
  final double alto;
  const _Divisor({required this.alto});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: alto,
      color: XoloyColors.desertBloom.withValues(alpha: 0.15),
    );
  }
}

// ── Módulos ──────────────────────────────────────────────────────────────────

class _SeccionModulos extends StatelessWidget {
  final int columnas;
  final _Tramo tramo;
  const _SeccionModulos({required this.columnas, required this.tramo});

  @override
  Widget build(BuildContext context) {
    // Se techa la división para que un séptimo módulo (o un cambio de
    // breakpoint) no deje la última fila a medias ni acorte el recorrido.
    final filas = (_modulos.length / columnas).ceil();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Título y "Ver reseñas" en la misma fila: el acceso deja de quedar
        // huérfano abajo a la izquierda y se lee como acción secundaria de la
        // sección.
        Row(
          children: [
            Expanded(
              child: Text(
                'Módulos',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: XoloyColors.paintedMesa,
                  fontSize: tramo.fuenteSeccion,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.2,
                ),
              ),
            ),
            const SizedBox(width: 16),
            const _BotonResenas(),
          ],
        ),
        SizedBox(height: tramo.gap / 2),
        for (var fila = 0; fila < filas; fila++) ...[
          if (fila > 0) const SizedBox(height: 12),
          SizedBox(
            height: tramo.altoModulo,
            child: Row(
              children: [
                for (var col = 0; col < columnas; col++) ...[
                  if (col > 0) const SizedBox(width: 12),
                  _celda(fila, col),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }

  /// Celda de la rejilla acotada a [_modulos].
  ///
  /// Si el número de módulos no es divisible por [columnas] (p. ej. al añadir
  /// un séptimo módulo), la última fila deja un hueco vacío con el mismo ancho
  /// de columna: no se accede fuera de rango y el último tile no se estira
  /// ni aparecen celdas raras.
  Widget _celda(int fila, int col) {
    final indice = fila * columnas + col;
    if (indice >= _modulos.length) {
      return const Expanded(child: SizedBox.shrink());
    }
    return Expanded(
      child: _ModuloTile(data: _modulos[indice], tramo: tramo),
    );
  }
}

class _ModData {
  final String label;
  final String descripcion;
  final String image;
  final IconData icon;
  const _ModData(this.label, this.descripcion, this.image, this.icon);
}

const _modulos = <_ModData>[
  _ModData(
    'Almacén',
    'Insumos y existencias',
    'assets/almacen_t.png',
    Icons.inventory_2_outlined,
  ),
  _ModData(
    'Manualidades',
    'Piezas hechas a mano',
    'assets/manualidades_t.png',
    Icons.brush_outlined,
  ),
  _ModData(
    'Miscelánea',
    'Productos sueltos y novedades',
    'assets/miselania_t.png',
    Icons.shopping_bag_outlined,
  ),
  _ModData(
    'Repartidor',
    'Entregas y rutas del día',
    'assets/repartidor_t.png',
    Icons.delivery_dining_outlined,
  ),
  _ModData(
    'Repostería',
    'Pedidos de pastelería',
    'assets/repostero_t.png',
    Icons.cake_outlined,
  ),
  _ModData(
    'Servicios',
    'Trabajos y cotizaciones',
    'assets/servicios_t.png',
    Icons.build_outlined,
  ),
];

/// Tarjeta de módulo con el lenguaje visual de `XoloyLugarCard`: mismo fondo
/// desertLichen, borde adobeRidge de 1.5, radio 18, título en mayúsculas con
/// relieve y una segunda línea de apoyo.
///
/// No reutiliza `XoloyLugarCard` porque esa tarjeta exige alto acotado (usa
/// `Expanded` y `AnimatedSize`) y abre un panel de detalle con puntos y botón:
/// para una rejilla de seis módulos queda apretada y con demasiada mecánica.
///
/// Es estática a propósito: conserva el borde y la sombra de reposo de las
/// tarjetas cliqueables, pero no tiene hover, cursor de clic ni `onTap`, para
/// no prometer una interacción que todavía no existe.
// TODO(catalogo): convertir en InkWell con onTap + Semantics(button: true)
// cuando exista la ruta de catálogo de cada módulo. No inventar navegación.
class _ModuloTile extends StatelessWidget {
  final _ModData data;
  final _Tramo tramo;
  const _ModuloTile({required this.data, required this.tramo});

  @override
  Widget build(BuildContext context) {
    final radioCaja = tramo.cajaIcono * 0.25;

    return Container(
      decoration: BoxDecoration(
        color: XoloyColors.desertLichen,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: XoloyColors.adobeRidge, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: XoloyColors.canyonRust.withValues(alpha: 0.08),
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: tramo.padModuloH,
          vertical: tramo.padModuloV,
        ),
        child: Row(
          children: [
            // Ilustración del módulo (assets _t), con el dibujo al doble en
            // pantallas grandes en vez de una mota de 40px.
            Container(
              width: tramo.cajaIcono,
              height: tramo.cajaIcono,
              padding: EdgeInsets.all(tramo.cajaIcono * 0.11),
              decoration: BoxDecoration(
                color: XoloyColors.desertBloom,
                borderRadius: BorderRadius.circular(radioCaja),
                border: Border.all(
                  color: XoloyColors.adobeRidge.withValues(alpha: 0.35),
                  width: 1,
                ),
              ),
              child: Image.asset(
                data.image,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => Icon(
                  data.icon,
                  size: tramo.iconoInterno,
                  color: XoloyColors.paintedMesa,
                ),
              ),
            ),
            SizedBox(width: tramo.huecoIcono),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    data.label.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: XoloyColors.paintedMesa,
                      fontSize: tramo.fuenteNombre,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                      height: 1.1,
                      shadows: [
                        Shadow(
                          color: XoloyColors.adobeRidge.withValues(alpha: 0.5),
                          offset: const Offset(1.2, 1.2),
                          blurRadius: 0,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    data.descripcion,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: XoloyColors.adobeRidge,
                      fontSize: tramo.fuenteDesc,
                      height: 1.25,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Acción secundaria de la sección de módulos. No se repite "Cobrar" aquí (es
/// el FAB) ni el mapa ni el cambio de modo (viven en el footer).
class _BotonResenas extends StatelessWidget {
  const _BotonResenas();

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: () => Navigator.pushNamed(context, AppRoutes.resenas),
      icon: const Icon(Icons.star_outline_rounded, size: 22),
      label: const Text('Ver reseñas'),
      style: OutlinedButton.styleFrom(
        foregroundColor: XoloyColors.paintedMesa,
        side: const BorderSide(color: XoloyColors.paintedMesa, width: 1.5),
        // Ancho acotado: el tema usa Size.fromHeight(52) y el botón se saldría
        // de la fila.
        minimumSize: const Size(64, 52),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    );
  }
}

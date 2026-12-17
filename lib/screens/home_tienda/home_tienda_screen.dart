import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../config/pagos_service.dart';
import '../../core/theme/xoloy_colors.dart';
import '../../core/providers/accesibilidad_provider.dart';
import '../../core/providers/empresa_activa_provider.dart';
import '../../core/providers/modo_provider.dart';
import '../../core/providers/perfil_provider.dart';
import '../../core/router/app_router.dart';
import '../../core/widgets/pago_confirmado.dart';
import '../../core/widgets/xoloy_footer.dart';
import '../../core/widgets/xoloy_header.dart';
import '../../core/widgets/xoloy_sidebar.dart';
import '../chat_screen.dart';
import '../recommendations/recommendations_screen.dart';

/// Inicio en Modo Tienda: resumen del día y secciones operativas (Almacén,
/// Entregas, Adelantos, Agenda, Ventas), elegidas con un selector de
/// píldoras, todo dentro de una sola pantalla (el scroll es solo respaldo).
/// Adelantos y Agenda solo se muestran si el negocio respondió que sí tiene
/// reservas/adelantos al registrarse ([PerfilNegocio.tieneReservas]); ese
/// dato se puede corregir después desde Mi perfil.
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
  /// Sección operativa visible en el bloque de píldoras.
  _SeccionTienda _seccionActiva = _SeccionTienda.almacen;

  /// Desde este ancho de pantalla la navegación pasa de header+footer
  /// horizontales a un [XoloySidebar] vertical fijo a la izquierda. Mismo
  /// umbral que Modo Usuario, ver [XoloySidebar].
  static const double _corteSidebar = 1100;

  void _irAPerfil(BuildContext context) =>
      Navigator.pushNamed(context, AppRoutes.perfil);

  /// Abre "Cerca de ti" tal como lo ve un cliente: le sirve al negocio para
  /// revisar cómo se ve su catálogo desde la perspectiva de Usuario. No es
  /// el mapa de negocios (ese no aplica en Modo Tienda, ver [XoloySidebar]).
  void _verComoCliente(BuildContext context) => Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => const RecommendationsScreen()),
  );

  void _cambiarAModoUsuario(BuildContext context) {
    ref.read(modoTiendaProvider.notifier).setUsuario();
    Navigator.pushReplacementNamed(context, AppRoutes.homeUsuario);
  }

  /// Las 5 secciones operativas como ítems de sidebar (mismo ícono/etiqueta
  /// que las píldoras, filtradas igual por [tieneReservas]).
  List<SeccionSidebarItem> _secciones({
    required _SeccionTienda activa,
    required bool tieneReservas,
  }) {
    return [
      for (final seccion in _SeccionTienda.values)
        if (tieneReservas || !seccion.esDeReservas)
          SeccionSidebarItem(
            icon: seccion.icono,
            label: seccion.etiqueta,
            activo: seccion == activa,
            onTap: () => setState(() => _seccionActiva = seccion),
          ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final letraGrande = ref.watch(letraGrandeProvider);
    // Sin negocio guardado (demo/tests) se asume que sí aplican: es el
    // comportamiento previo a este filtro y evita ocultar secciones antes
    // de que termine de cargar el perfil local.
    final tieneReservas =
        ref.watch(perfilNegocioProvider)?.tieneReservas ?? true;
    // Si el negocio desactivó reservas/adelantos mientras había una de estas
    // dos secciones seleccionada, se muestra Almacén en su lugar sin perder
    // la selección (por si la reactivan luego).
    final seccionMostrada = (!tieneReservas && _seccionActiva.esDeReservas)
        ? _SeccionTienda.almacen
        : _seccionActiva;

    return Scaffold(
      backgroundColor: XoloyColors.desertBloom,
      // El control "Aa" del header escala la letra, igual que en Usuario.
      // LayoutBuilder (no MediaQuery) decide sidebar vs. header+footer: en
      // tests MediaQuery vale 800x600 fijo y el sidebar nunca se activaría.
      body: MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(getTextScale(letraGrande))),
        child: LayoutBuilder(
          builder: (context, outerLimits) {
            final usarSidebar = outerLimits.maxWidth >= _corteSidebar;

            if (usarSidebar) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  XoloySidebar(
                    esTienda: true,
                    onPerfilTap: () => _irAPerfil(context),
                    onCambiarModo: () => _cambiarAModoUsuario(context),
                    onVerComoCliente: () => _verComoCliente(context),
                    secciones: _secciones(
                      activa: seccionMostrada,
                      tieneReservas: tieneReservas,
                    ),
                  ),
                  Expanded(
                    child: _cuerpoConScroll(
                      seccionMostrada: seccionMostrada,
                      tieneReservas: tieneReservas,
                      incluirFooter: false,
                      mostrarPildoras: false,
                    ),
                  ),
                ],
              );
            }

            return Column(
              children: [
                // ── Header unificado (mismo que Usuario) ─────────────────
                XoloyHeader(
                  subtitulo: 'Modo POS',
                  onPerfilTap: () => _irAPerfil(context),
                ),
                Expanded(
                  child: _cuerpoConScroll(
                    seccionMostrada: seccionMostrada,
                    tieneReservas: tieneReservas,
                    incluirFooter: true,
                    mostrarPildoras: true,
                  ),
                ),
              ],
            );
          },
        ),
      ),

      // ── Xolito (si aplica) + FAB Cobrar / QR ───────────────────────────────
      // La franja inferior del footer (72px) le deja libre el hueco al FAB;
      // Xolito se acomoda a su izquierda en la misma franja, nunca encima.
      floatingActionButton: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (_modoXolito(seccionMostrada) != _ModoXolito.oculto) ...[
            _XolitoBadge(
              modo: _modoXolito(seccionMostrada),
              seccion: seccionMostrada,
            ),
            const SizedBox(width: 12),
          ],
          FloatingActionButton.extended(
            onPressed: () => Navigator.pushNamed(context, AppRoutes.pos),
            // Del tema (no fijo a canyonRust): en Modo Tienda el acento es
            // paintedMesa, ver XoloyTheme.tienda.
            backgroundColor: Theme.of(context).colorScheme.primary,
            foregroundColor: XoloyColors.desertBloom,
            elevation: 4,
            icon: const Icon(Icons.qr_code_rounded),
            label: const Text(
              'Cobrar / QR',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
            ),
          ),
        ],
      ),
    );
  }

  /// Cuerpo scrollable (resumen del día + secciones operativas), con el
  /// footer al final del scroll cuando la pantalla usa header horizontal
  /// ([incluirFooter]); con [XoloySidebar] el footer no aplica, sus accesos
  /// ya viven en el sidebar. El selector de píldoras ([mostrarPildoras]) se
  /// oculta en ese mismo caso: las secciones ya se eligen desde el sidebar.
  Widget _cuerpoConScroll({
    required _SeccionTienda seccionMostrada,
    required bool tieneReservas,
    required bool incluirFooter,
    required bool mostrarPildoras,
  }) {
    return LayoutBuilder(
      builder: (context, limits) {
        final ancho = limits.maxWidth;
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
                    child: _Cuerpo(
                      tramo: tramo,
                      seccionActiva: seccionMostrada,
                      tieneReservas: tieneReservas,
                      mostrarPildoras: mostrarPildoras,
                      onCambiarSeccion: (seccion) =>
                          setState(() => _seccionActiva = seccion),
                    ),
                  ),
                  if (incluirFooter)
                    XoloyFooter(
                      // El ancho real lo decide el LayoutBuilder:
                      // MediaQuery puede no coincidir con el cuerpo
                      // (en tests viene de la ventana, no del lienzo).
                      esAncho: enFilas,
                      ancho: ancho,
                      esTienda: true,
                      onCambiarModo: () => _cambiarAModoUsuario(context),
                      onVerComoCliente: () => _verComoCliente(context),
                    ),
                ],
              ),
            ),
          ],
        );
      },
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
  /// Alto total disponible para el cuerpo de la sección activa (tabla,
  /// lista o tarjetas), bajo el selector de píldoras.
  final double alturaContenido;

  /// Cuerpo de letra de los datos clave de cada sección (montos, ganancia,
  /// saldo pendiente, totales): nunca por debajo de 15px.
  final double fuenteFila;

  /// Cuerpo de letra de las etiquetas/datos secundarios de cada sección
  /// (nombres, horas, folios, chips de estado, píldoras): nunca por debajo
  /// de 13px.
  final double fuenteFilaSec;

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
    required this.alturaContenido,
    required this.fuenteFila,
    required this.fuenteFilaSec,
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
    alturaContenido: 204,
    fuenteFila: 15,
    fuenteFilaSec: 13,
    padResumenV: 16,
    padResumenH: 20,
    iconoResumen: 22,
    fuenteValor: 19,
    fuenteEtiqueta: 13,
    altoDivisor: 44,
    gap: 24,
  );

  /// 1440x900: más aire sin acercarse al límite de 768.
  static const mediano = _Tramo(
    alturaContenido: 312,
    fuenteFila: 16.5,
    fuenteFilaSec: 14,
    padResumenV: 22,
    padResumenH: 26,
    iconoResumen: 26,
    fuenteValor: 22,
    fuenteEtiqueta: 13.5,
    altoDivisor: 48,
    gap: 34,
  );

  /// 1920x1080 y más: el bloque llena el alto y los datos tienen presencia.
  static const grande = _Tramo(
    alturaContenido: 432,
    fuenteFila: 18,
    fuenteFilaSec: 15,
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
//  CUERPO: resumen y secciones operativas
// ════════════════════════════════════════════════════════════════════════════

/// Agrupa las secciones en un bloque centrado en el alto disponible.
/// `mainAxisSize.min` es a propósito: el bloque mide lo que mide su contenido
/// y queda centrado, sin repartir huecos enormes entre secciones.
class _Cuerpo extends StatelessWidget {
  final _Tramo tramo;
  final _SeccionTienda seccionActiva;
  final bool tieneReservas;
  final bool mostrarPildoras;
  final ValueChanged<_SeccionTienda> onCambiarSeccion;
  const _Cuerpo({
    required this.tramo,
    required this.seccionActiva,
    required this.tieneReservas,
    required this.mostrarPildoras,
    required this.onCambiarSeccion,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      // Vertical contenido a propósito: a 1366x768 el alto es justo y unos
      // píxeles de más obligan a desplazar la pantalla.
      padding: const EdgeInsets.fromLTRB(36, 12, 36, 12),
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
              _SeccionesTienda(
                activa: seccionActiva,
                onCambiar: onCambiarSeccion,
                tramo: tramo,
                tieneReservas: tieneReservas,
                mostrarPildoras: mostrarPildoras,
              ),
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
    final totalVentas = _ventas.fold<double>(0, (acc, v) => acc + v.total);

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: tramo.padResumenH,
        vertical: tramo.padResumenV,
      ),
      decoration: BoxDecoration(
        color: XoloyColors.paintedMesa,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: XoloyColors.paintedMesa.withValues(alpha: 0.35),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: _StatItem(
              tramo: tramo,
              label: 'Ventas hoy',
              value: formatearPesos(totalVentas),
              icon: Icons.trending_up_rounded,
            ),
          ),
          _Divisor(alto: tramo.altoDivisor),
          Expanded(
            child: _StatItem(
              tramo: tramo,
              label: 'Cobros',
              value: '${_ventas.length}',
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

// ════════════════════════════════════════════════════════════════════════════
//  SELECTOR DE SECCIONES (píldoras)
// ════════════════════════════════════════════════════════════════════════════

enum _SeccionTienda { almacen, entregas, adelantos, agenda, ventas }

extension on _SeccionTienda {
  String get etiqueta => switch (this) {
    _SeccionTienda.almacen => 'Almacén',
    _SeccionTienda.entregas => 'Entregas',
    _SeccionTienda.adelantos => 'Adelantos',
    _SeccionTienda.agenda => 'Agenda',
    _SeccionTienda.ventas => 'Ventas',
  };

  IconData get icono => switch (this) {
    _SeccionTienda.almacen => Icons.inventory_2_outlined,
    _SeccionTienda.entregas => Icons.delivery_dining_outlined,
    _SeccionTienda.adelantos => Icons.payments_outlined,
    _SeccionTienda.agenda => Icons.event_outlined,
    _SeccionTienda.ventas => Icons.receipt_long_outlined,
  };

  /// true para las dos secciones que solo aplican a negocios con reservas y
  /// adelantos (ver [PerfilNegocio.tieneReservas]).
  bool get esDeReservas =>
      this == _SeccionTienda.adelantos || this == _SeccionTienda.agenda;
}

/// Selector de sección (píldoras) y, debajo, el cuerpo de la sección activa
/// con una altura acotada por [_Tramo.alturaContenido]: así nunca hace falta
/// un `ListView` dentro del `SliverFillRemaining(hasScrollBody: false)` de la
/// pantalla, que lanza error de dimensiones intrínsecas.
///
/// Las píldoras solo se pintan si [mostrarPildoras]: con el sidebar activo
/// la sección ya se elige desde ahí (ver [SeccionSidebarItem] en
/// [XoloySidebar]) y repetir el selector aquí sería redundante.
class _SeccionesTienda extends StatelessWidget {
  final _SeccionTienda activa;
  final ValueChanged<_SeccionTienda> onCambiar;
  final _Tramo tramo;
  final bool tieneReservas;
  final bool mostrarPildoras;
  const _SeccionesTienda({
    required this.activa,
    required this.onCambiar,
    required this.tramo,
    required this.tieneReservas,
    required this.mostrarPildoras,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (mostrarPildoras) ...[
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final seccion in _SeccionTienda.values)
                if (tieneReservas || !seccion.esDeReservas)
                  _PildoraSeccion(
                    seccion: seccion,
                    activa: seccion == activa,
                    tramo: tramo,
                    onTap: () => onCambiar(seccion),
                  ),
            ],
          ),
          SizedBox(height: tramo.gap / 2),
        ],
        SizedBox(
          height: tramo.alturaContenido,
          child: _ContenidoSeccion(seccion: activa, tramo: tramo),
        ),
      ],
    );
  }
}

class _PildoraSeccion extends StatelessWidget {
  final _SeccionTienda seccion;
  final bool activa;
  final _Tramo tramo;
  final VoidCallback onTap;
  const _PildoraSeccion({
    required this.seccion,
    required this.activa,
    required this.tramo,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final fondo = activa ? XoloyColors.paintedMesa : XoloyColors.desertLichen;
    final frente = activa ? XoloyColors.desertBloom : XoloyColors.paintedMesa;

    return Semantics(
      button: true,
      selected: activa,
      label: seccion.etiqueta,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: fondo,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: XoloyColors.adobeRidge, width: 1.5),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(seccion.icono, size: 18, color: frente),
                const SizedBox(width: 8),
                Text(
                  seccion.etiqueta,
                  style: TextStyle(
                    color: frente,
                    fontSize: tramo.fuenteFilaSec,
                    fontWeight: FontWeight.w700,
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

class _ContenidoSeccion extends StatelessWidget {
  final _SeccionTienda seccion;
  final _Tramo tramo;
  const _ContenidoSeccion({required this.seccion, required this.tramo});

  @override
  Widget build(BuildContext context) {
    return switch (seccion) {
      _SeccionTienda.almacen => _SeccionAlmacen(tramo: tramo),
      _SeccionTienda.entregas => _SeccionEntregas(tramo: tramo),
      _SeccionTienda.adelantos => _SeccionAdelantos(tramo: tramo),
      _SeccionTienda.agenda => _SeccionAgenda(tramo: tramo),
      _SeccionTienda.ventas => _SeccionVentas(tramo: tramo),
    };
  }
}

// ── Chip de estado reutilizado por Entregas y Ventas ────────────────────────

class _ChipEstado extends StatelessWidget {
  final String texto;
  final Color color;
  final _Tramo tramo;
  const _ChipEstado({
    required this.texto,
    required this.color,
    required this.tramo,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color, width: 1.2),
      ),
      child: Text(
        texto,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: color,
          fontSize: tramo.fuenteFilaSec,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
//  1) ALMACÉN Y COSTOS
// ════════════════════════════════════════════════════════════════════════════

/// Almacén real del negocio elegido en [empresaActivaProvider]: lee
/// `productos` de Supabase (incluye `stock`/`costo_mxn`, agregados aparte
/// del catálogo público porque solo le sirven al dueño del negocio). Sin
/// negocio elegido no intenta nada contra la red, solo avisa.
class _SeccionAlmacen extends ConsumerStatefulWidget {
  final _Tramo tramo;
  const _SeccionAlmacen({required this.tramo});

  @override
  ConsumerState<_SeccionAlmacen> createState() => _SeccionAlmacenState();
}

class _SeccionAlmacenState extends ConsumerState<_SeccionAlmacen> {
  String? _empresaCargada;
  List<Map<String, dynamic>> _productos = [];
  bool _cargando = false;

  Future<void> _cargar(String empresaId) async {
    setState(() => _cargando = true);
    try {
      final filas = await Supabase.instance.client
          .from('productos')
          .select()
          .eq('empresa_id', empresaId)
          .order('orden_visual');
      if (!mounted) return;
      setState(() {
        _productos = List<Map<String, dynamic>>.from(filas);
        _empresaCargada = empresaId;
        _cargando = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final empresa = ref.watch(empresaActivaProvider);

    if (empresa == null) {
      return const Center(
        child: Text(
          'Elige un negocio desde "Cambiar a Modo Tienda" para ver su '
          'almacén.',
          textAlign: TextAlign.center,
          style: TextStyle(color: XoloyColors.grisXolo),
        ),
      );
    }

    if (_empresaCargada != empresa.id && !_cargando) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _cargar(empresa.id));
    }

    if (_cargando) {
      return const Center(
        child: CircularProgressIndicator(color: XoloyColors.canyonRust),
      );
    }

    if (_productos.isEmpty) {
      return const Center(
        child: Text(
          'Este negocio todavía no tiene productos cargados. Agrégalos '
          'desde "Vender" (POS).',
          textAlign: TextAlign.center,
          style: TextStyle(color: XoloyColors.grisXolo),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _filaAlmacen(
          tramo: widget.tramo,
          esEncabezado: true,
          producto: 'Producto',
          stock: 'Stock',
          costo: 'Costo',
          precio: 'Precio',
          gananciaU: 'Ganancia u.',
          gananciaT: 'Ganancia total',
        ),
        for (final p in _productos)
          Expanded(child: _filaAlmacenDesdeSupabase(widget.tramo, p)),
      ],
    );
  }
}

/// Arma la fila de [_filaAlmacen] desde una fila real de `productos`. Sin
/// costo cargado todavía no se puede calcular ganancia, así que se muestra
/// "—" en vez de inventar un número.
Widget _filaAlmacenDesdeSupabase(_Tramo tramo, Map<String, dynamic> p) {
  final precio = (p['precio_mxn'] as num).toDouble();
  final stock = (p['stock'] as num?)?.toInt() ?? 0;
  final costo = (p['costo_mxn'] as num?)?.toDouble();

  return _filaAlmacen(
    tramo: tramo,
    producto: p['nombre'] as String,
    stock: '$stock',
    costo: costo != null ? formatearPesos(costo) : '—',
    precio: formatearPesos(precio),
    gananciaU: costo != null ? formatearPesos(precio - costo) : '—',
    gananciaT: costo != null ? formatearPesos((precio - costo) * stock) : '—',
  );
}

Widget _filaAlmacen({
  required _Tramo tramo,
  required String producto,
  required String stock,
  required String costo,
  required String precio,
  required String gananciaU,
  required String gananciaT,
  bool esEncabezado = false,
}) {
  Widget celda(
    String texto,
    int flex, {
    bool resaltar = false,
    TextAlign alinear = TextAlign.left,
  }) {
    return Expanded(
      flex: flex,
      child: Text(
        texto,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: alinear,
        style: TextStyle(
          color: esEncabezado
              ? XoloyColors.paintedMesa
              : (resaltar ? XoloyColors.canyonRust : XoloyColors.textoOscuro),
          fontSize: (esEncabezado || !resaltar)
              ? tramo.fuenteFilaSec
              : tramo.fuenteFila,
          fontWeight: esEncabezado
              ? FontWeight.w700
              : (resaltar ? FontWeight.w800 : FontWeight.w600),
        ),
      ),
    );
  }

  return Container(
    decoration: BoxDecoration(
      color: esEncabezado ? XoloyColors.desertLichen : null,
      border: Border(
        bottom: BorderSide(
          color: XoloyColors.adobeRidge.withValues(
            alpha: esEncabezado ? 0.5 : 0.18,
          ),
          width: esEncabezado ? 1.5 : 1,
        ),
      ),
    ),
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    alignment: Alignment.center,
    child: Row(
      children: [
        celda(producto, 3),
        celda(stock, 1, alinear: TextAlign.center),
        celda(costo, 2, resaltar: true),
        celda(precio, 2, resaltar: true),
        celda(gananciaU, 2, resaltar: true),
        celda(gananciaT, 2, resaltar: true),
      ],
    ),
  );
}

// ════════════════════════════════════════════════════════════════════════════
//  2) ENTREGAS
// ════════════════════════════════════════════════════════════════════════════

enum _EstadoEntrega { pendiente, enCamino, entregada }

extension on _EstadoEntrega {
  String get etiqueta => switch (this) {
    _EstadoEntrega.pendiente => 'Pendiente',
    _EstadoEntrega.enCamino => 'En camino',
    _EstadoEntrega.entregada => 'Entregada',
  };

  Color get color => switch (this) {
    _EstadoEntrega.pendiente => XoloyColors.sunbakedClay,
    _EstadoEntrega.enCamino => XoloyColors.paintedMesa,
    _EstadoEntrega.entregada => XoloyColors.sagebrush,
  };
}

class _Entrega {
  final String cliente;
  final String direccion;
  final String hora;
  final _EstadoEntrega estado;
  const _Entrega(this.cliente, this.direccion, this.hora, this.estado);
}

const _entregas = <_Entrega>[
  _Entrega(
    'Rosa Elena Pérez',
    'Av. Juárez 215, Centro',
    '11:30',
    _EstadoEntrega.pendiente,
  ),
  _Entrega(
    'Miguel Ángel Torres',
    'Calle Hidalgo 48, Barrio Alto',
    '13:00',
    _EstadoEntrega.enCamino,
  ),
  _Entrega(
    'Lucía Fernández',
    'Privada del Roble 12',
    '09:15',
    _EstadoEntrega.entregada,
  ),
  _Entrega(
    'Jorge Iván Soto',
    'Camino Real 88, San Pedro',
    '15:45',
    _EstadoEntrega.pendiente,
  ),
];

class _SeccionEntregas extends StatelessWidget {
  final _Tramo tramo;
  const _SeccionEntregas({required this.tramo});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final e in _entregas)
          Expanded(
            child: _filaEntrega(tramo: tramo, entrega: e),
          ),
      ],
    );
  }
}

Widget _filaEntrega({required _Tramo tramo, required _Entrega entrega}) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
    decoration: BoxDecoration(
      border: Border(
        bottom: BorderSide(
          color: XoloyColors.adobeRidge.withValues(alpha: 0.18),
        ),
      ),
    ),
    child: Row(
      children: [
        Expanded(
          flex: 3,
          child: Text(
            entrega.cliente,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: tramo.fuenteFilaSec,
              fontWeight: FontWeight.w700,
              color: XoloyColors.textoOscuro,
            ),
          ),
        ),
        Expanded(
          flex: 4,
          child: Text(
            entrega.direccion,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: tramo.fuenteFilaSec,
              color: XoloyColors.adobeRidge,
            ),
          ),
        ),
        Expanded(
          flex: 1,
          child: Text(
            entrega.hora,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: tramo.fuenteFilaSec,
              color: XoloyColors.paintedMesa,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(width: 8),
        _ChipEstado(
          texto: entrega.estado.etiqueta,
          color: entrega.estado.color,
          tramo: tramo,
        ),
      ],
    ),
  );
}

// ════════════════════════════════════════════════════════════════════════════
//  3) ADELANTOS
// ════════════════════════════════════════════════════════════════════════════

class _Adelanto {
  final String usuarioId;
  final String concepto;
  final double acordado;
  final double recibido;
  final bool pendienteVerificar;
  const _Adelanto(
    this.usuarioId,
    this.concepto,
    this.acordado,
    this.recibido,
    this.pendienteVerificar,
  );

  /// Lo que falta por cobrar de este adelanto.
  double get saldoPendiente => acordado - recibido;
}

const _adelantos = <_Adelanto>[
  _Adelanto('USR-1042', 'Pastel de bodas 3 pisos', 1200.00, 600.00, true),
  _Adelanto('USR-0876', 'Encargo velas aromáticas x20', 350.00, 350.00, false),
  _Adelanto('USR-1210', 'Café de olla, pedido especial', 500.00, 200.00, true),
];

bool get _hayAdelantoPendiente => _adelantos.any((a) => a.pendienteVerificar);

class _SeccionAdelantos extends StatelessWidget {
  final _Tramo tramo;
  const _SeccionAdelantos({required this.tramo});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final a in _adelantos)
          Expanded(
            child: _filaAdelanto(tramo: tramo, adelanto: a),
          ),
      ],
    );
  }
}

Widget _etiquetaMonto(
  String etiqueta,
  String monto,
  _Tramo tramo, {
  bool resaltar = false,
}) {
  return Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        etiqueta,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: tramo.fuenteFilaSec,
          color: XoloyColors.grisXolo,
        ),
      ),
      Text(
        monto,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: resaltar ? tramo.fuenteFila : tramo.fuenteFilaSec,
          fontWeight: resaltar ? FontWeight.w800 : FontWeight.w700,
          color: resaltar ? XoloyColors.canyonRust : XoloyColors.textoOscuro,
        ),
      ),
    ],
  );
}

Widget _filaAdelanto({required _Tramo tramo, required _Adelanto adelanto}) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
    decoration: BoxDecoration(
      color: adelanto.pendienteVerificar
          ? XoloyColors.sunbakedClay.withValues(alpha: 0.16)
          : null,
      border: Border(
        bottom: BorderSide(
          color: XoloyColors.adobeRidge.withValues(alpha: 0.18),
        ),
      ),
    ),
    child: Row(
      children: [
        Expanded(
          flex: 3,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                adelanto.usuarioId,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: tramo.fuenteFilaSec,
                  fontWeight: FontWeight.w800,
                  color: XoloyColors.paintedMesa,
                ),
              ),
              Text(
                adelanto.concepto,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: tramo.fuenteFilaSec,
                  color: XoloyColors.adobeRidge,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          flex: 2,
          child: _etiquetaMonto(
            'Acordado',
            formatearPesos(adelanto.acordado),
            tramo,
          ),
        ),
        Expanded(
          flex: 2,
          child: _etiquetaMonto(
            'Recibido',
            formatearPesos(adelanto.recibido),
            tramo,
          ),
        ),
        Expanded(
          flex: 2,
          child: _etiquetaMonto(
            'Saldo',
            formatearPesos(adelanto.saldoPendiente),
            tramo,
            resaltar: true,
          ),
        ),
        if (adelanto.pendienteVerificar) ...[
          const SizedBox(width: 8),
          _ChipEstado(
            texto: 'Por verificar',
            color: XoloyColors.canyonRust,
            tramo: tramo,
          ),
        ],
      ],
    ),
  );
}

// ════════════════════════════════════════════════════════════════════════════
//  4) AGENDA
// ════════════════════════════════════════════════════════════════════════════

class _EventoAgenda {
  final String fecha;
  final String franja;
  final String titulo;
  final String cliente;
  const _EventoAgenda(this.fecha, this.franja, this.titulo, this.cliente);
}

const _agenda = <_EventoAgenda>[
  _EventoAgenda(
    'Hoy',
    '10:00–12:00',
    'Entrega café de olla',
    'Rosa Elena Pérez',
  ),
  _EventoAgenda(
    'Hoy',
    '16:00–17:00',
    'Recoger velas en tienda',
    'Miguel Ángel Torres',
  ),
  _EventoAgenda(
    'Mañana',
    '09:00–10:00',
    'Entrega pastel de bodas',
    'Lucía Fernández',
  ),
  _EventoAgenda(
    'Mañana',
    '16:00–18:00',
    'Cotización de carpintería',
    'Jorge Iván Soto',
  ),
];

class _SeccionAgenda extends StatelessWidget {
  final _Tramo tramo;
  const _SeccionAgenda({required this.tramo});

  @override
  Widget build(BuildContext context) {
    final grupos = <String, List<_EventoAgenda>>{};
    for (final evento in _agenda) {
      grupos.putIfAbsent(evento.fecha, () => []).add(evento);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final fecha in grupos.keys) ...[
          Text(
            fecha,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: tramo.fuenteFilaSec,
              fontWeight: FontWeight.w800,
              color: XoloyColors.paintedMesa,
              letterSpacing: 0.3,
            ),
          ),
          for (final evento in grupos[fecha]!)
            Expanded(
              child: _filaAgenda(tramo: tramo, evento: evento),
            ),
        ],
      ],
    );
  }
}

Widget _filaAgenda({required _Tramo tramo, required _EventoAgenda evento}) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
    alignment: Alignment.centerLeft,
    child: Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: XoloyColors.desertOasis.withValues(alpha: 0.35),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            evento.franja,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: tramo.fuenteFilaSec,
              fontWeight: FontWeight.w700,
              color: XoloyColors.paintedMesa,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            '${evento.titulo} · ${evento.cliente}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: tramo.fuenteFilaSec,
              color: XoloyColors.textoOscuro,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    ),
  );
}

// ════════════════════════════════════════════════════════════════════════════
//  5) VENTAS Y WHATSAPP
// ════════════════════════════════════════════════════════════════════════════

/// Solo para el resumen del día ([_ResumenDia]): el detalle real de ventas
/// vive en [_SeccionVentas], que lee `pedidos` de Supabase.
enum _EstadoVenta { cotizada, pagada, pendientePago }

class _Venta {
  final String folio;
  final String cliente;

  /// Dígitos del teléfono en formato wa.me: "52" + 10 dígitos, sin signos.
  final String telefono;
  final double total;
  final _EstadoVenta estado;
  const _Venta(
    this.folio,
    this.cliente,
    this.telefono,
    this.total,
    this.estado,
  );
}

const _ventas = <_Venta>[
  _Venta(
    'V-00231',
    'Carlos Jiménez',
    '525512345678',
    340.00,
    _EstadoVenta.pagada,
  ),
  _Venta(
    'V-00232',
    'Ana Lucía Ramos',
    '525587654321',
    1200.00,
    _EstadoVenta.cotizada,
  ),
  _Venta(
    'V-00233',
    'Jorge Iván Soto',
    '525598765432',
    180.00,
    _EstadoVenta.pendientePago,
  ),
];

bool get _hayEntregaDelDia =>
    _entregas.any((e) => e.estado != _EstadoEntrega.entregada);

/// Ventas reales del negocio elegido en [empresaActivaProvider]: lee
/// `pedidos` a través del backend (esa tabla no tiene política pública de
/// lectura en Supabase, a diferencia del catálogo). Sin cliente/teléfono
/// -`pedidos` no los guarda, no hay cuentas de usuario todavía- así que no
/// hay botón de WhatsApp como en la fila de ejemplo.
class _SeccionVentas extends ConsumerStatefulWidget {
  final _Tramo tramo;
  const _SeccionVentas({required this.tramo});

  @override
  ConsumerState<_SeccionVentas> createState() => _SeccionVentasState();
}

class _SeccionVentasState extends ConsumerState<_SeccionVentas> {
  String? _empresaCargada;
  List<VentaReal> _ventasReales = [];
  bool _cargando = false;

  Future<void> _cargar(String empresaId) async {
    setState(() => _cargando = true);
    final ventas = await PagosService().listarVentas(empresaId);
    if (!mounted) return;
    setState(() {
      _ventasReales = ventas;
      _empresaCargada = empresaId;
      _cargando = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final empresa = ref.watch(empresaActivaProvider);

    if (empresa == null) {
      return const Center(
        child: Text(
          'Elige un negocio desde "Cambiar a Modo Tienda" para ver sus '
          'ventas.',
          textAlign: TextAlign.center,
          style: TextStyle(color: XoloyColors.grisXolo),
        ),
      );
    }

    if (_empresaCargada != empresa.id && !_cargando) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _cargar(empresa.id));
    }

    if (_cargando) {
      return const Center(
        child: CircularProgressIndicator(color: XoloyColors.canyonRust),
      );
    }

    if (_ventasReales.isEmpty) {
      return const Center(
        child: Text(
          'Este negocio todavía no tiene ventas registradas.',
          textAlign: TextAlign.center,
          style: TextStyle(color: XoloyColors.grisXolo),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final v in _ventasReales)
          Expanded(
            child: _filaVentaReal(tramo: widget.tramo, venta: v),
          ),
      ],
    );
  }
}

(String, Color) _estadoVentaReal(String estado) => switch (estado) {
  'pagado' => ('Pagado', XoloyColors.sagebrush),
  'entregado' => ('Entregado', XoloyColors.paintedMesa),
  'cancelado' => ('Cancelado', XoloyColors.canyonRust),
  _ => ('Pendiente de pago', XoloyColors.sunbakedClay),
};

String _formatearFechaCorta(DateTime fecha) {
  final local = fecha.toLocal();
  final dia = local.day.toString().padLeft(2, '0');
  final mes = local.month.toString().padLeft(2, '0');
  final hora = local.hour.toString().padLeft(2, '0');
  final minuto = local.minute.toString().padLeft(2, '0');
  return '$dia/$mes $hora:$minuto';
}

Widget _filaVentaReal({required _Tramo tramo, required VentaReal venta}) {
  final (textoEstado, colorEstado) = _estadoVentaReal(venta.estado);
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
    decoration: BoxDecoration(
      border: Border(
        bottom: BorderSide(
          color: XoloyColors.adobeRidge.withValues(alpha: 0.18),
        ),
      ),
    ),
    child: Row(
      children: [
        Expanded(
          flex: 2,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                venta.numRef ?? venta.id.substring(0, 8),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: tramo.fuenteFilaSec,
                  fontWeight: FontWeight.w700,
                  color: XoloyColors.textoOscuro,
                ),
              ),
              Text(
                venta.origen == 'pos' ? 'Punto de venta' : 'Pedido web',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: tramo.fuenteFilaSec,
                  color: XoloyColors.grisXolo,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          flex: 2,
          child: Text(
            _formatearFechaCorta(venta.creadoEn),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: tramo.fuenteFilaSec,
              color: XoloyColors.adobeRidge,
            ),
          ),
        ),
        Expanded(
          flex: 1,
          child: Text(
            formatearPesos(venta.totalMxn),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: tramo.fuenteFila,
              fontWeight: FontWeight.w800,
              color: XoloyColors.canyonRust,
            ),
          ),
        ),
        const SizedBox(width: 8),
        _ChipEstado(texto: textoEstado, color: colorEstado, tramo: tramo),
      ],
    ),
  );
}

// ════════════════════════════════════════════════════════════════════════════
//  XOLITO EN MODO TIENDA
// ════════════════════════════════════════════════════════════════════════════

enum _ModoXolito { completo, discreto, oculto }

/// Xolito solo tiene algo que hacer en Ventas/Adelantos (verificar un
/// adelanto, mandar un comprobante) o cuando hay un pendiente operativo del
/// día; en Almacén/Entregas/Agenda se oculta o se reduce a un punto
/// discreto para no distraer con una mascota sin tarea.
_ModoXolito _modoXolito(_SeccionTienda seccion) {
  if (seccion == _SeccionTienda.ventas || seccion == _SeccionTienda.adelantos) {
    return _ModoXolito.completo;
  }
  if (_hayAdelantoPendiente || _hayEntregaDelDia) {
    return _ModoXolito.discreto;
  }
  return _ModoXolito.oculto;
}

/// Abre el chat de Xolito con el ayudante de negocio. Le pasa en qué
/// sección estaba el dueño del negocio ([seccion]) para que el primer
/// acceso rápido que ofrezca sea el más relevante ahí (ver
/// [ChatScreen.seccionTienda]).
void _abrirChatXolito(BuildContext context, _SeccionTienda seccion) {
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => ChatScreen(modoTienda: true, seccionTienda: seccion.name),
    ),
  );
}

/// Badge de Xolito: imagen + "Xolito" en modo completo, un círculo pequeño
/// con punto de aviso en modo discreto. El ancho máximo de 170 más el texto
/// en `Flexible` con una sola línea garantiza que nunca se desborda, ni con
/// letra grande ni en pantallas angostas (ahí además se reduce a solo
/// icono).
class _XolitoBadge extends StatelessWidget {
  final _ModoXolito modo;
  final _SeccionTienda seccion;
  const _XolitoBadge({required this.modo, required this.seccion});

  @override
  Widget build(BuildContext context) {
    if (modo == _ModoXolito.oculto) return const SizedBox.shrink();

    final anchoPantalla = MediaQuery.sizeOf(context).width;
    final esDiscreto = modo == _ModoXolito.discreto;
    final soloIcono = esDiscreto || anchoPantalla < 480;
    final lado = esDiscreto ? 40.0 : 48.0;
    final pendiente = _hayAdelantoPendiente || _hayEntregaDelDia;

    final mensaje = _hayAdelantoPendiente
        ? 'Tienes adelantos por verificar'
        : (_hayEntregaDelDia
              ? 'Hay entregas pendientes hoy'
              : '¡Hola! Soy Xolito, tu asistente');

    // TODO(xolito-tienda): reemplazar por una ilustración de Xolito en el
    // mismo estilo "kawaii" que el resto de Modo Tienda (familia `_t` de
    // assets/) cuando exista. Antes mostraba assets/xolito.webp, un estilo
    // de robot que no pertenece a ninguna de las dos familias de Xolito
    // (alebrije en Usuario, kawaii en Tienda) y rompía la consistencia.
    final imagen = Icon(
      Icons.pets_rounded,
      size: lado * 0.55,
      color: XoloyColors.paintedMesa,
    );

    final Widget contenido = soloIcono
        ? SizedBox(
            width: lado,
            height: lado,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Center(child: imagen),
                if (pendiente)
                  Positioned(
                    top: -2,
                    right: -2,
                    child: Container(
                      width: 12,
                      height: 12,
                      decoration: const BoxDecoration(
                        color: XoloyColors.canyonRust,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
          )
        : ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 170),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  imagen,
                  const SizedBox(width: 8),
                  const Flexible(
                    child: Text(
                      'Xolito',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: XoloyColors.paintedMesa,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );

    return Tooltip(
      message: mensaje,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: () => _abrirChatXolito(context, seccion),
          child: Container(
            height: lado,
            decoration: BoxDecoration(
              color: XoloyColors.tarjetaClara,
              shape: soloIcono ? BoxShape.circle : BoxShape.rectangle,
              borderRadius: soloIcono ? null : BorderRadius.circular(lado / 2),
              border: Border.all(color: XoloyColors.adobeRidge, width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: XoloyColors.canyonRust.withValues(alpha: 0.12),
                  blurRadius: 5,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: contenido,
          ),
        ),
      ),
    );
  }
}

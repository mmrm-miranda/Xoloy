import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/xoloy_colors.dart';
import '../../core/providers/accesibilidad_provider.dart';
import '../../core/providers/modo_provider.dart';
import '../../core/router/app_router.dart';
import '../../core/widgets/xoloy_header.dart';
import '../../core/widgets/xoloy_footer.dart';
import '../../core/widgets/xoloy_lugar_card.dart';
import '../../core/widgets/xoloy_sidebar.dart';
import '../selector_negocio_screen.dart';

/// Pantalla de inicio en Modo Usuario: saludo, buscador real que filtra las
/// categorías y tarjetas expandibles, con la mascota sola a la izquierda.
///
/// El ancho de las columnas se decide con el ancho real del cuerpo
/// ([LayoutBuilder]), no con MediaQuery, para que el corte no dependa de
/// cuándo llega el tamaño de la ventana.
///
/// El alto se resuelve con un [SliverFillRemaining]: con poco contenido las
/// tarjetas se estiran hasta llenar el hueco (sin scroll) y con más contenido
/// el sliver cede al alto natural de las tarjetas y la pantalla desplaza.
class HomeUsuarioScreen extends ConsumerStatefulWidget {
  const HomeUsuarioScreen({super.key});

  @override
  ConsumerState<HomeUsuarioScreen> createState() => _HomeUsuarioScreenState();
}

class _HomeUsuarioScreenState extends ConsumerState<HomeUsuarioScreen> {
  /// Texto del buscador; filtra las tarjetas por título y descripción.
  /// Es la única fuente de verdad del filtro: el controller solo espeja lo
  /// que se ve escrito en el campo.
  String _consulta = '';

  /// Espeja el texto visible del campo. Vive aquí (no dentro de `_Buscador`)
  /// para que limpiar desde el botón vacíe también el texto pintado.
  final TextEditingController _buscadorController = TextEditingController();

  /// Conserva el foco del campo al pulsar limpiar (no se cierra el teclado
  /// ni salta el cursor fuera).
  final FocusNode _buscadorFoco = FocusNode();

  @override
  void dispose() {
    _buscadorController.dispose();
    _buscadorFoco.dispose();
    super.dispose();
  }

  /// Desde este ancho de pantalla la navegación pasa de header+footer
  /// horizontales a un [XoloySidebar] vertical fijo a la izquierda, como en
  /// apps de escritorio. Coincide con el umbral que ya usaba el cuerpo para
  /// dedicarle su propia columna a la mascota: a partir de ahí ya se
  /// considera "escritorio ancho". Por debajo, la pila de móvil/tablet
  /// (header arriba, footer al final del scroll) sigue igual.
  static const double _corteSidebar = 1100;

  void _irAPerfil() => Navigator.pushNamed(context, AppRoutes.perfil);

  /// Antes de entrar a Modo Tienda pide elegir un negocio real (no hay
  /// registro/auth real todavía, ver [SelectorNegocioScreen]): así Xolito,
  /// el POS y el resto del panel saben contra qué negocio están operando
  /// desde el primer momento, no solo al llegar al POS.
  Future<void> _cambiarAModoTienda() async {
    final eligio = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const SelectorNegocioScreen()),
    );
    if (eligio != true || !mounted) return;
    ref.read(modoTiendaProvider.notifier).setTienda();
    Navigator.pushReplacementNamed(context, AppRoutes.homeTienda);
  }

  @override
  Widget build(BuildContext context) {
    final letraGrande = ref.watch(letraGrandeProvider);
    final textScale = getTextScale(letraGrande);

    return MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(textScaler: TextScaler.linear(textScale)),
      child: Scaffold(
        backgroundColor: XoloyColors.desertBloom,
        // LayoutBuilder y no MediaQuery: en tests MediaQuery vale 800x600
        // fijo y el sidebar nunca se activaría; el ancho real del lienzo
        // solo lo da el LayoutBuilder (mismo motivo que el resto de la
        // pantalla, ver comentarios de [_cuerpo]).
        body: LayoutBuilder(
          builder: (context, limits) {
            final usarSidebar = limits.maxWidth >= _corteSidebar;
            return usarSidebar
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      XoloySidebar(
                        esTienda: false,
                        onPerfilTap: _irAPerfil,
                        onMapa: _abrirMapa,
                        onCambiarModo: _cambiarAModoTienda,
                      ),
                      Expanded(child: _cuerpo(incluirFooter: false)),
                    ],
                  )
                : Column(
                    children: [
                      XoloyHeader(onPerfilTap: _irAPerfil),
                      Expanded(child: _cuerpo(incluirFooter: true)),
                    ],
                  );
          },
        ),

        // Nota: el FAB de Xolito vuelve cuando exista la vista de detalle de
        // una tienda o cotización; en el inicio de Usuario no se muestra.
      ),
    );
  }

  /// Cuerpo scrollable (saludo + buscador + tarjetas), con el footer al
  /// final del scroll cuando la pantalla usa header horizontal
  /// ([incluirFooter]); con [XoloySidebar] el footer no aplica, sus accesos
  /// ya viven en el sidebar.
  Widget _cuerpo({required bool incluirFooter}) {
    return LayoutBuilder(
      builder: (context, limits) {
        // Corte por ancho real del cuerpo: ≥1100 deja la mascota en
        // su propia columna; ≥720 pone las tarjetas en fila. Con el
        // sidebar activo el ancho ya llega descontado, así que este
        // mismo umbral se autoajusta sin umbrales propios.
        final esAncho = limits.maxWidth >= 1100;
        final enFila = limits.maxWidth >= 720;
        final tarjetas = _categoriasFiltradas();

        // Tramos por alto real del cuerpo: en monitores grandes las
        // tarjetas y la mascota crecen para aprovechar el alto, en
        // vez de dejar el sobrante como aire en los márgenes. En
        // 1366x768 se quedan como estaban (400 y 210x240).
        final alto = limits.maxHeight;
        final altoTarjetas = alto >= 950
            ? 520.0
            : (alto >= 800 ? 430.0 : 400.0);
        final mascotaAlto = alto >= 950 ? 300.0 : (alto >= 800 ? 265.0 : 240.0);
        final mascotaAncho = mascotaAlto * 0.875;

        // Tope de la ilustración de las tarjetas: se decide aquí,
        // con el mismo tramo de alto (640 en 1080, 520 en 900,
        // 640 en 768/móvil), y viaja a la tarjeta como parámetro.
        // Así la tarjeta no tiene umbrales propios por MediaQuery.
        // En móvil el hueco real manda (la imagen está en Expanded);
        // el tope solo evita que crezca sin límite en pantallas
        // enormes.
        final topeIlustracion = alto >= 950
            ? 640.0
            : (alto >= 800 ? 520.0 : 640.0);

        final cuerpo = esAncho
            ? _cuerpoAncho(
                tarjetas: tarjetas,
                enFila: enFila,
                altoTarjetas: altoTarjetas,
                mascotaAncho: mascotaAncho,
                mascotaAlto: mascotaAlto,
                topeIlustracion: topeIlustracion,
              )
            : _cuerpoCompacto(
                tarjetas: tarjetas,
                enFila: enFila,
                altoTarjetas: altoTarjetas,
                topeIlustracion: topeIlustracion,
              );

        return CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            // SliverFillRemaining acota el alto del cuerpo al del
            // viewport cuando el contenido es corto (las tarjetas
            // con Expanded comen el sobrante y no hay scroll) y, si
            // el contenido es más alto, se queda con su alto
            // natural y la pantalla desplaza.
            SliverFillRemaining(
              hasScrollBody: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: cuerpo),
                  if (incluirFooter)
                    XoloyFooter(
                      // El ancho real lo decide el LayoutBuilder:
                      // MediaQuery puede no coincidir con el cuerpo
                      // (en tests viene de la ventana, no del lienzo).
                      esAncho: enFila,
                      ancho: limits.maxWidth,
                      esTienda: false,
                      onCambiarModo: _cambiarAModoTienda,
                      onMapa: _abrirMapa,
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  void _alCambiarConsulta(String valor) => setState(() => _consulta = valor);

  /// Vacía el texto pintado y el filtro a la vez (el `onChanged` no se dispara
  /// con cambios programáticos, así que ambos se actualizan juntos aquí).
  void _limpiarBusqueda() {
    _buscadorController.clear();
    setState(() => _consulta = '');
    // El botón del sufijo no está dentro del foco del campo: se lo devolvemos
    // para que el usuario pueda seguir escribiendo sin volver a tocar el campo.
    _buscadorFoco.requestFocus();
  }

  void _abrirMapa() => Navigator.pushNamed(context, AppRoutes.mapa);

  /// Categorías que pasan el filtro del buscador (sin acentos ni mayúsculas).
  List<_CategoriaData> _categoriasFiltradas() {
    final consulta = _sinTildes(_consulta.trim());
    if (consulta.isEmpty) return _categorias;
    return _categorias
        .where(
          (c) => _sinTildes('${c.titulo} ${c.descripcion}').contains(consulta),
        )
        .toList();
  }

  // ── Cuerpo con mascota en columna propia (≥1100px) ─────────────────────────
  Widget _cuerpoAncho({
    required List<_CategoriaData> tarjetas,
    required bool enFila,
    required double altoTarjetas,
    required double mascotaAncho,
    required double mascotaAlto,
    required double topeIlustracion,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
      child: Row(
        // center y no stretch: la mascota mantiene su alto (que crece en
        // pantallas altas) y no se estira. _columnaContenido es flex y llena
        // el resto con su mainAxisSize.
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // ── Izquierda: solo la mascota ─────────────────────────────────────
          _MascotaUsuario(ancho: mascotaAncho, alto: mascotaAlto),
          const SizedBox(width: 28),

          // ── Derecha: saludo + buscador + tarjetas ─────────────────────────
          Expanded(
            child: _columnaContenido(
              tarjetas: tarjetas,
              enFila: enFila,
              altoTarjetas: altoTarjetas,
              topeIlustracion: topeIlustracion,
            ),
          ),
        ],
      ),
    );
  }

  // ── Cuerpo compacto (móvil y tablet) ───────────────────────────────────────
  Widget _cuerpoCompacto({
    required List<_CategoriaData> tarjetas,
    required bool enFila,
    required double altoTarjetas,
    required double topeIlustracion,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // El contenido es el que se estira; la mascota queda fija abajo.
          Expanded(
            child: _columnaContenido(
              tarjetas: tarjetas,
              enFila: enFila,
              altoTarjetas: altoTarjetas,
              topeIlustracion: topeIlustracion,
            ),
          ),
          const SizedBox(height: 24),
          const Center(child: _MascotaUsuario(ancho: 168, alto: 168)),
        ],
      ),
    );
  }

  /// Saludo + buscador + tarjetas, en ese orden y con el buscador alineado
  /// con las tarjetas (mismo ancho, debajo del saludo).
  Widget _columnaContenido({
    required List<_CategoriaData> tarjetas,
    required bool enFila,
    required double altoTarjetas,
    required double topeIlustracion,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _Saludo(),
        const SizedBox(height: 14),
        // Ancho máximo: un buscador de 1600px se ve desproporcionado. Se
        // alinea a la izquierda con el saludo y en pantallas angostas sigue
        // ocupando todo el ancho disponible.
        Align(
          alignment: Alignment.centerLeft,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: _Buscador(
              controller: _buscadorController,
              focusNode: _buscadorFoco,
              onChanged: _alCambiarConsulta,
              onLimpiar: _limpiarBusqueda,
            ),
          ),
        ),
        const SizedBox(height: 18),
        Expanded(
          child: _contenidoTarjetas(
            tarjetas: tarjetas,
            enFila: enFila,
            altoTarjetas: altoTarjetas,
            topeIlustracion: topeIlustracion,
          ),
        ),
      ],
    );
  }

  Widget _contenidoTarjetas({
    required List<_CategoriaData> tarjetas,
    required bool enFila,
    required double altoTarjetas,
    required double topeIlustracion,
  }) {
    if (tarjetas.isEmpty) {
      return _EstadoVacio(consulta: _consulta, onVerMapa: _abrirMapa);
    }
    return _RejillaTarjetas(
      tarjetas: tarjetas,
      enFila: enFila,
      altoMaximo: altoTarjetas,
      topeIlustracion: topeIlustracion,
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
//  WIDGETS INTERNOS
// ════════════════════════════════════════════════════════════════════════════

class _Saludo extends StatelessWidget {
  const _Saludo();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: const [
        Text(
          'Comercios de tu zona',
          style: TextStyle(
            color: XoloyColors.paintedMesa,
            fontSize: 30,
            fontWeight: FontWeight.w800,
            height: 1.15,
          ),
        ),
        SizedBox(height: 6),
        Text(
          'Pide, cotiza y paga al instante sin comisión',
          style: TextStyle(
            color: XoloyColors.adobeRidge,
            fontSize: 18,
            height: 1.3,
          ),
        ),
      ],
    );
  }
}

// ── Buscador real ─────────────────────────────────────────────────────────────
class _Buscador extends StatelessWidget {
  /// Controller y foco viven en el `State` de la pantalla: el texto no se
  /// pierde entre rebuilds y el botón de limpiar puede vaciarlo de verdad.
  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;
  final VoidCallback onLimpiar;

  const _Buscador({
    required this.controller,
    required this.focusNode,
    required this.onChanged,
    required this.onLimpiar,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      key: const Key('buscadorCategorias'),
      controller: controller,
      focusNode: focusNode,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      style: const TextStyle(
        color: XoloyColors.textoOscuro,
        fontSize: 15,
        height: 1.3,
      ),
      decoration: InputDecoration(
        hintText: 'Busca comida, servicios o tiendas',
        hintStyle: const TextStyle(
          color: XoloyColors.grisXolo,
          fontSize: 15,
          height: 1.3,
        ),
        prefixIcon: Padding(
          padding: const EdgeInsets.all(12),
          child: Image.asset(
            'assets/lupa.png',
            width: 24,
            height: 24,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => const Icon(
              Icons.search_rounded,
              size: 24,
              color: XoloyColors.paintedMesa,
            ),
          ),
        ),
        suffixIcon: controller.text.isEmpty
            ? null
            : IconButton(
                key: const Key('limpiarBusqueda'),
                tooltip: 'Limpiar búsqueda',
                onPressed: onLimpiar,
                icon: const Icon(
                  Icons.close_rounded,
                  color: XoloyColors.grisXolo,
                ),
              ),
        filled: true,
        fillColor: XoloyColors.tarjetaClara,
        contentPadding: const EdgeInsets.symmetric(
          vertical: 14,
          horizontal: 16,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(
            color: XoloyColors.adobeRidge,
            width: 1.5,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: XoloyColors.canyonRust, width: 2),
        ),
      ),
    );
  }
}

// ── Rejilla de tarjetas expandibles ──────────────────────────────────────────
class _RejillaTarjetas extends StatelessWidget {
  final List<_CategoriaData> tarjetas;
  final bool enFila;

  /// Tope de alto de la fila de tarjetas, elegido por la pantalla según el
  /// alto real (400 en 1366x768, más en monitores altos).
  final double altoMaximo;

  /// Tope de la ilustración de cada tarjeta, calculado por la pantalla en el
  /// mismo tramo de alto y pasado a `XoloyLugarCard` como parámetro.
  final double topeIlustracion;

  const _RejillaTarjetas({
    required this.tarjetas,
    required this.enFila,
    required this.altoMaximo,
    required this.topeIlustracion,
  });

  @override
  Widget build(BuildContext context) {
    final cards = [
      for (final categoria in tarjetas)
        XoloyLugarCard(
          titulo: categoria.titulo,
          descripcion: categoria.descripcion,
          imagen: categoria.imagen,
          puntos: categoria.puntos,
          etiquetaAccion: categoria.accion,
          topeIlustracion: topeIlustracion,
          onAbrir: () => Navigator.pushNamed(context, AppRoutes.mapa),
        ),
    ];

    // El alto llega acotado desde el SliverFillRemaining, así que las
    // tarjetas pueden ser flex: en fila comparten el ancho y se estiran a la
    // altura de la fila; apiladas comparten el alto de la columna.
    if (!enFila) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < cards.length; i++) ...[
            if (i > 0) const SizedBox(height: 16),
            Expanded(child: cards[i]),
          ],
        ],
      );
    }

    final rejilla = Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < cards.length; i++) ...[
          if (i > 0) const SizedBox(width: 16),
          Expanded(child: cards[i]),
        ],
      ],
    );

    // En pantallas altas sobra cuerpo: el alto de las tarjetas se acota al
    // tope del tramo y el sobrante queda como margen simétrico arriba y abajo,
    // así no se leen estiradas y huecas. El tope no cambia el alto intrínseco
    // cuando la tarjeta ya es más baja (1366x768), porque ConstrainedBox
    // devuelve min(intrínseco, altoMaximo).
    return Align(
      alignment: Alignment.center,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: altoMaximo),
        child: rejilla,
      ),
    );
  }
}

// ── Estado vacío del buscador ─────────────────────────────────────────────────
class _EstadoVacio extends StatelessWidget {
  final String consulta;
  final VoidCallback onVerMapa;

  const _EstadoVacio({required this.consulta, required this.onVerMapa});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            consulta.trim().isEmpty
                ? 'Aún no hay categorías para mostrar'
                : 'Sin resultados para «${consulta.trim()}»',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: XoloyColors.adobeRidge,
              fontSize: 17,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: onVerMapa,
            // Ancho acotado: el tema usa Size.fromHeight(52), que reventaría
            // si el botón recibiera un ancho ilimitado.
            style: ElevatedButton.styleFrom(minimumSize: const Size(64, 52)),
            child: const Text('Ver en el mapa'),
          ),
        ],
      ),
    );
  }
}

// ── Mascota principal ─────────────────────────────────────────────────────────
class _MascotaUsuario extends StatelessWidget {
  const _MascotaUsuario({this.ancho = 210, this.alto = 240});

  final double ancho;
  final double alto;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: ancho,
      height: alto,
      child: Image.asset(
        'assets/principal_u.png',
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => const SizedBox.shrink(),
      ),
    );
  }
}

// ── Categorías de la pantalla ─────────────────────────────────────────────────
class _CategoriaData {
  final String titulo;
  final String descripcion;
  final String imagen;
  final List<String> puntos;
  final String accion;

  const _CategoriaData({
    required this.titulo,
    required this.descripcion,
    required this.imagen,
    required this.puntos,
    required this.accion,
  });
}

const _categorias = <_CategoriaData>[
  _CategoriaData(
    titulo: 'Comida y antojos',
    descripcion: 'Restaurantes, antojitos y postres para pedir ya',
    imagen: 'assets/gastronomia_u.png',
    puntos: [
      '0% comisión con CoDi',
      'Pide al instante',
      'Comprobante al pagar',
    ],
    accion: 'Ver menú',
  ),
  _CategoriaData(
    titulo: 'Servicios y oficios',
    descripcion: 'Carpinteros, plomeros, electricistas y oficios cerca de ti',
    imagen: 'assets/servicios_u.png',
    puntos: [
      'Carpinteros',
      'Plomeros',
      'Electricistas',
      'Cotiza antes de contratar',
      'Pago con CoDi sin comisión',
    ],
    accion: 'Explorar',
  ),
  _CategoriaData(
    titulo: 'Compras y tiendas',
    descripcion: 'Artesanías, ropa y cosas del mercado local',
    imagen: 'assets/compras_u.png',
    puntos: [
      'Recoge en tienda o pide envío',
      'Precio a la vista',
      'Paga con CoDi',
    ],
    accion: 'Ver tiendas',
  ),
];

/// Quita acentos y pasa a minúsculas para comparar la búsqueda con el texto
/// que ve el usuario.
String _sinTildes(String texto) {
  const acentos = <String, String>{
    'á': 'a',
    'é': 'e',
    'í': 'i',
    'ó': 'o',
    'ú': 'u',
    'ü': 'u',
    'ñ': 'n',
  };
  final salida = StringBuffer();
  for (final letra in texto.toLowerCase().split('')) {
    salida.write(acentos[letra] ?? letra);
  }
  return salida.toString();
}

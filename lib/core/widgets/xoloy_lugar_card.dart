import 'package:flutter/material.dart';
import '../theme/xoloy_colors.dart';

/// Tarjeta de lugar o categoría con **tamaño fijo**.
///
/// No cambia de alto ni de ancho en ningún estado: al abrirse, la ilustración
/// se desliza hacia la derecha y, en el espacio que deja libre a la izquierda,
/// aparece la lista de puntos clave con checks. El encabezado en mayúsculas y
/// la descripción se quedan donde están.
///
/// Se abre con el hover del mouse, con el toque y con el foco de teclado:
/// Enter o Espacio la alternan (el `InkWell` convierte esas teclas en
/// `ActivateIntent`). Si se pasa [onAbrir], el panel ofrece el botón de acción.
///
/// La animación la lleva un `AnimationController` (280 ms, `easeOutCubic`) y
/// se salta al estado final si el sistema pide reducir el movimiento.
///
/// No usa `LayoutBuilder` ni `MediaQuery` para posicionar nada: este subárbol
/// vive bajo el `SliverFillRemaining` de la pantalla, que consulta alturas
/// intrínsecas, y un `LayoutBuilder` ahí revienta. Por eso el hueco de la
/// ilustración es un `Stack` con **todos** sus hijos en `Positioned.fill`
/// (los posicionados no aportan color a las intrinsics) y el movimiento se
/// hace animando un `FractionallySizedBox` (fracción del hueco, no píxeles):
/// la imagen se encoge hacia la derecha y queda **completa**, sin recortarse.
/// El hueco además aporta una altura intrínseca mínima: en la pila móvil la
/// pantalla reparte el alto por esa intrínseca y sin ella la ilustración y el
/// panel se quedaban casi sin espacio.
///
/// Va dentro de un contenedor de **alto acotado** (una fila con
/// `CrossAxisAlignment.stretch` o una columna con `Expanded`): la ilustración
/// es flexible, así que con un alto sin acotar Flutter reporta un error de
/// layout en vez de dejarla crecer.
class XoloyLugarCard extends StatefulWidget {
  const XoloyLugarCard({
    super.key,
    required this.titulo,
    required this.descripcion,
    required this.imagen,
    required this.puntos,
    this.etiquetaAccion,
    this.onAbrir,
    this.topeIlustracion,
  });

  /// Título del lugar o categoría; se pinta en mayúsculas.
  final String titulo;

  /// Descripción breve, en español.
  final String descripcion;

  /// Asset con la ilustración (`_u` en Modo Usuario, `_t` en Modo Tienda).
  final String imagen;

  /// Puntos clave que aparecen al abrir la tarjeta.
  final List<String> puntos;

  /// Texto del botón de acción. Se muestra solo si hay [onAbrir].
  final String? etiquetaAccion;

  /// Abre el negocio. Si es null, la tarjeta solo se abre.
  final VoidCallback? onAbrir;

  /// Tope en px del ancho/alto de la ilustración.
  ///
  /// Lo decide la pantalla con su propio `LayoutBuilder` (el mismo que acota
  /// el alto de la tarjeta), para que no existan dos umbrales distintos que
  /// puedan discrepar. Si es null se usa [_topeIlustracionPorDefecto], válido
  /// para montajes aislados (tests, previews) y móvil.
  final double? topeIlustracion;

  @override
  State<XoloyLugarCard> createState() => _XoloyLugarCardState();
}

class _XoloyLugarCardState extends State<XoloyLugarCard>
    with SingleTickerProviderStateMixin {
  /// Tope conservador para cuando la tarjeta no recibe
  /// [XoloyLugarCard.topeIlustracion].
  static const double _topeIlustracionPorDefecto = 140;

  /// Duración del deslizamiento de la ilustración y del panel.
  static const Duration _duracion = Duration(milliseconds: 280);

  /// Fracción del hueco que ocupa el panel de detalles al abrirse. La
  /// ilustración se queda con el resto (1 − 0.45 = 0.55), así que nunca se
  /// enciman y el perro cabe entero a la derecha.
  static const double _anchoPanel = 0.45;

  /// Altura mínima que el hueco aporta a la altura **intrínseca** de la
  /// tarjeta. En la pila estrecha (móvil) la pantalla reparte el alto por esa
  /// intrínseca; sin este mínimo, el hueco quedaba casi en cero y la
  /// ilustración y el panel de puntos no cabían. El cromo de la tarjeta se
  /// apretó en la misma medida para que este aumento no infle la tarjeta.
  static const double _altoMinimoHueco = 166;

  /// Duración del fundido de la línea de acento y de la descripción del pie.
  static const Duration _duracionOpacidad = Duration(milliseconds: 220);

  /// Alto mínimo del pie de la tarjeta. Cerrada muestra la línea y la
  /// descripción; abierta, el botón de acción (52 px, el mínimo de los botones
  /// del tema) ocupando el mismo bloque. Así el pie no cambia de alto entre
  /// estados y la tarjeta tampoco, pero con letra grande el bloque puede
  /// crecer por encima de este mínimo en vez de recortar el texto.
  static const double _altoPieMinimo = 52;

  late final AnimationController _control;

  /// 0→1 con `easeOutCubic`: encoge la ilustración de 1.0 a 0.55 del hueco.
  late final Animation<double> _desliz;

  /// 0.28→1: aparece el panel una vez la ilustración ya se movió.
  late final Animation<double> _aparicion;

  /// Pequeño empuje del panel desde la izquierda (fracción de su ancho).
  late final Animation<Offset> _entradaPanel;

  bool _hover = false;
  bool _foco = false;
  bool _seleccionado = false;
  bool _sinAnimacion = false;

  /// Abierta por hover, por foco de teclado o por toque (selección).
  bool get _abierta => _hover || _foco || _seleccionado;

  @override
  void initState() {
    super.initState();
    _control = AnimationController(vsync: this, duration: _duracion);
    _desliz = CurvedAnimation(parent: _control, curve: Curves.easeOutCubic);
    _aparicion = CurvedAnimation(
      parent: _control,
      curve: const Interval(0.28, 1, curve: Curves.easeOut),
    );
    _entradaPanel = Tween<Offset>(
      begin: const Offset(-0.04, 0),
      end: Offset.zero,
    ).animate(_aparicion);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sinAnimacion = MediaQuery.disableAnimationsOf(context);
    // Con "reducir movimiento" la tarjeta ya abierta se pinta en su estado
    // final; si se activa a mitad de camino, salta sin animar.
    if (_sinAnimacion) _control.value = _abierta ? 1 : 0;
  }

  @override
  void dispose() {
    _control.dispose();
    super.dispose();
  }

  /// Lleva el control al estado que marcan `_hover`, `_foco` y
  /// `_seleccionado`, o salta de golpe si hay que reducir el movimiento.
  void _sincronizar() {
    if (_sinAnimacion) {
      _control.value = _abierta ? 1 : 0;
    } else if (_abierta) {
      _control.forward();
    } else {
      _control.reverse();
    }
  }

  void _alternar() {
    setState(() => _seleccionado = !_seleccionado);
    _sincronizar();
  }

  void _alEntrarOSalir(bool dentro) {
    setState(() => _hover = dentro);
    _sincronizar();
  }

  void _alCambiarFoco(bool foco) {
    setState(() => _foco = foco);
    _sincronizar();
  }

  @override
  Widget build(BuildContext context) {
    final abierta = _abierta;

    // Al abrirse, el pie cambia la línea y la descripción por la acción. Si la
    // tarjeta no tiene acción, el pie se queda tal cual: no ocultamos texto
    // para dejar un hueco vacío.
    final ocultarPie = abierta && widget.onAbrir != null;

    // El tope viaja como parámetro desde el `LayoutBuilder` de la pantalla
    // (ahí ya se decide el alto de la tarjeta), así que la tarjeta no usa
    // `MediaQuery` ni umbrales propios.
    final topeIlustracion =
        widget.topeIlustracion ?? _topeIlustracionPorDefecto;

    // Con "reducir movimiento" el pie también cambia sin fundido.
    final duracionOpacidad = _sinAnimacion ? Duration.zero : _duracionOpacidad;

    return MouseRegion(
      onEnter: (_) => _alEntrarOSalir(true),
      onExit: (_) => _alEntrarOSalir(false),
      cursor: SystemMouseCursors.click,
      child: Semantics(
        container: true,
        button: true,
        selected: _seleccionado,
        expanded: abierta,
        label: '${widget.titulo}. ${widget.descripcion}',
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                XoloyColors.desertLichen,
                XoloyColors.tarjetaClara,
              ],
            ),
            borderRadius: BorderRadius.circular(28),
            // Sin borde: la tarjeta flota sobre una sombra cálida en vez de
            // quedar encerrada en un recuadro, para que no se lea como una
            // celda de tabla.
            boxShadow: [
              BoxShadow(
                color: XoloyColors.canyonRust.withValues(
                  alpha: abierta ? 0.30 : 0.14,
                ),
                blurRadius: abierta ? 26 : 16,
                offset: Offset(0, abierta ? 10 : 6),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: _alternar,
              onFocusChange: _alCambiarFoco,
              borderRadius: BorderRadius.circular(28),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 7, 14, 7),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _TituloRelieve(widget.titulo),
                    const SizedBox(height: 5),
                    // El hueco no crece ni encoge: el alto de la tarjeta lo
                    // fija el resto de la columna. Al abrir solo cambia la
                    // opacidad del pie, que sigue reservando su espacio.
                    Expanded(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          minHeight: _altoMinimoHueco,
                        ),
                        child: _hueco(
                          abierta: abierta,
                          topeIlustracion: topeIlustracion,
                        ),
                      ),
                    ),
                    const SizedBox(height: 5),
                    // Pie de alto compartido entre estados: cerrada enseña
                    // la línea y la descripción, abierta la acción. El
                    // contenido cerrado es el que define el alto (la acción
                    // se superpone abajo), así con letra grande el bloque
                    // crece en vez de recortar el texto.
                    ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: _altoPieMinimo,
                      ),
                      child: Stack(
                        children: [
                          AnimatedOpacity(
                            opacity: ocultarPie ? 0 : 1,
                            duration: duracionOpacidad,
                            curve: Curves.easeOut,
                            child: IgnorePointer(
                              ignoring: ocultarPie,
                              child: ExcludeSemantics(
                                excluding: ocultarPie,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    _LineaAcento(abierta: abierta),
                                    const SizedBox(height: 6),
                                    Text(
                                      widget.descripcion,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: XoloyColors.textoOscuro,
                                        fontSize: 15,
                                        height: 1.35,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          if (widget.onAbrir != null)
                            Positioned.fill(
                              // Igual que el panel: el botón solo existe en el
                              // árbol mientras se ve algo de él. Cerrada del
                              // todo no hay botón (ni widgets ni semántica);
                              // al cerrarse se desmonta cuando el fundido
                              // termina.
                              child: AnimatedBuilder(
                                animation: _control,
                                builder: (context, hijo) {
                                  if (_control.value <= 0.001) {
                                    return const SizedBox.shrink();
                                  }
                                  return hijo!;
                                },
                                child: AnimatedOpacity(
                                  opacity: abierta ? 1 : 0,
                                  duration: duracionOpacidad,
                                  curve: Curves.easeOut,
                                  child: IgnorePointer(
                                    ignoring: !abierta,
                                    child: ExcludeSemantics(
                                      excluding: !abierta,
                                      child: Align(
                                        alignment: Alignment.bottomCenter,
                                        child: ElevatedButton(
                                          onPressed: widget.onAbrir,
                                          style: ElevatedButton.styleFrom(
                                            minimumSize: const Size(64, 52),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 12,
                                            ),
                                          ),
                                          child: Text(
                                            widget.etiquetaAccion ?? 'Abrir',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Hueco de la ilustración: la imagen se encoge hacia la derecha y el panel
  /// de detalles entra por la izquierda, sin cambiar el tamaño de la tarjeta
  /// ni recortar al Xolo.
  Widget _hueco({required bool abierta, required double topeIlustracion}) {
    return AnimatedBuilder(
      animation: _control,
      builder: (context, _) {
        // El panel solo vive en el árbol mientras se ve algo de él: cerrada
        // del todo no existe (ni en widgets ni para el lector de pantalla).
        final mostrarPanel = abierta || _control.value > 0.001;

        // De 1.0 (cerrada) a 0.55 (abierta): la imagen cabe entera a la
        // derecha, justo al lado del panel, sin salirse del hueco.
        final anchoIlustracion = 1 - _anchoPanel * _desliz.value;

        return Stack(
          fit: StackFit.expand,
          clipBehavior: Clip.hardEdge,
          children: [
            // Ilustración: se encoge en ancho manteniendo `BoxFit.contain`,
            // así el dibujo se reduce pero nunca se corta contra el borde.
            Positioned.fill(
              child: Align(
                alignment: Alignment.centerRight,
                child: FractionallySizedBox(
                  widthFactor: anchoIlustracion,
                  heightFactor: 1,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: topeIlustracion,
                      maxHeight: topeIlustracion,
                    ),
                    // SizedBox.expand: sin esto la imagen se queda en su
                    // tamaño natural y deja aire muerto alrededor; así ocupa
                    // todo el hueco que le cede la tarjeta.
                    child: SizedBox.expand(
                      child: Image.asset(
                        widget.imagen,
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) => const Icon(
                          Icons.storefront_rounded,
                          size: 60,
                          color: XoloyColors.paintedMesa,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            // Panel de detalles: ocupa el lateral izquierdo con fondo opaco
            // para que la ilustración no se transparente detrás del texto.
            if (mostrarPanel)
              Positioned.fill(
                child: IgnorePointer(
                  ignoring: !abierta,
                  child: ExcludeSemantics(
                    excluding: !abierta,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: FractionallySizedBox(
                        widthFactor: _anchoPanel,
                        heightFactor: 1,
                        child: FadeTransition(
                          opacity: _aparicion,
                          child: SlideTransition(
                            position: _entradaPanel,
                            child: DecoratedBox(
                              // desertLichen, no tarjetaClara: el blanco puro
                              // no combinaba con el degradado de la tarjeta
                              // (desertLichen → tarjetaClara) y se veía como
                              // un bloque ajeno al abrir el panel.
                              decoration: const BoxDecoration(
                                color: XoloyColors.desertLichen,
                              ),
                              child: _Detalle(puntos: widget.puntos),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Título en formato normal (no mayúsculas, sin relieve duro): color sólido
/// y peso fuerte bastan para que destaque sin que la tarjeta se lea como una
/// etiqueta de catálogo.
class _TituloRelieve extends StatelessWidget {
  final String titulo;
  const _TituloRelieve(this.titulo);

  @override
  Widget build(BuildContext context) {
    return Text(
      titulo,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(
        color: XoloyColors.paintedMesa,
        fontSize: 18,
        fontWeight: FontWeight.w800,
        height: 1.15,
      ),
    );
  }
}

/// Línea de acento bajo la ilustración: ocupa una fracción corta de la
/// tarjeta (~22 %) y crece hasta el ancho completo en canyonRust cuando la
/// tarjeta está abierta.
///
/// Usa [AnimatedFractionallySizedBox] en vez de `LayoutBuilder` porque el
/// cuerpo de la pantalla mide alturas intrínsecas al pasar por un
/// `SliverFillRemaining`, y un `LayoutBuilder` no puede devolver dimensiones
/// intrínsecas: su sola presencia rompe el layout con
/// "LayoutBuilder does not support returning intrinsic dimensions".
class _LineaAcento extends StatelessWidget {
  final bool abierta;
  const _LineaAcento({required this.abierta});

  /// Fracción del ancho de la tarjeta que ocupa la línea cerrada.
  static const double _fraccionCerrada = 0.22;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: AnimatedFractionallySizedBox(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        alignment: Alignment.centerLeft,
        widthFactor: abierta ? 1.0 : _fraccionCerrada,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          height: 3,
          decoration: BoxDecoration(
            color: abierta ? XoloyColors.canyonRust : XoloyColors.desertOasis,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
      ),
    );
  }
}

/// Contenido del panel lateral: lista corta de puntos con checks.
///
/// Los puntos van en un `SingleChildScrollView` flexible: con letra grande o
/// una lista larga el panel se desplaza en vez de desbordar. La acción de la
/// tarjeta vive en el pie, no aquí.
class _Detalle extends StatelessWidget {
  final List<String> puntos;

  const _Detalle({required this.puntos});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 3, 6, 3),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [for (final punto in puntos) _Punto(texto: punto)],
        ),
      ),
    );
  }
}

class _Punto extends StatelessWidget {
  final String texto;
  const _Punto({required this.texto});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.check_rounded,
            size: 18,
            color: XoloyColors.sagebrush,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              texto,
              style: const TextStyle(
                color: XoloyColors.textoOscuro,
                fontSize: 14,
                height: 1.25,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

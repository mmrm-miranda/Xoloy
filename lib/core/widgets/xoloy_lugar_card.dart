import 'package:flutter/material.dart';
import '../theme/xoloy_colors.dart';

/// Tarjeta expandible de lugar o categoría de Xoloy.
///
/// Encabezado en mayúsculas con un relieve de doble capa, ilustración
/// central y una línea de acento que crece al interactuar. Se abre con el
/// hover del mouse, con el toque y con el foco de teclado: Enter o Espacio
/// la alternan (el `InkWell` convierte esas teclas en `ActivateIntent`).
/// Al abrirse revela una lista breve de puntos clave con checks y, si se
/// pasa [onAbrir], el botón para abrir el negocio.
///
/// No usa alturas fijas: la ilustración es flexible y crece con el sobrante
/// que le dé su contenedor (y encoge si el contenedor es bajo), así que
/// aguanta la escala de letra grande.
///
/// Va dentro de un contenedor de **alto acotado** (una fila con
/// `CrossAxisAlignment.stretch` o una columna con `Expanded`): al ser la
/// ilustración flexible, con un alto sin acotar Flutter reporta un error de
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

  /// Puntos clave que aparecen al expandir la tarjeta.
  final List<String> puntos;

  /// Texto del botón de acción. Se muestra solo si hay [onAbrir].
  final String? etiquetaAccion;

  /// Abre el negocio. Si es null, la tarjeta solo se expande.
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

class _XoloyLugarCardState extends State<XoloyLugarCard> {
  /// Tope conservador (el de 1366x768 y móvil) para cuando la tarjeta no
  /// recibe [XoloyLugarCard.topeIlustracion].
  static const double _topeIlustracionPorDefecto = 140;

  bool _hover = false;
  bool _foco = false;
  bool _seleccionado = false;

  /// Abierta por hover, por foco de teclado o por toque (selección).
  bool get _abierta => _hover || _foco || _seleccionado;

  void _alternar() => setState(() => _seleccionado = !_seleccionado);

  @override
  Widget build(BuildContext context) {
    final abierta = _abierta;

    // El tope viaja como parámetro desde el `LayoutBuilder` de la pantalla
    // (ahí ya se decide el alto de la tarjeta), así que la tarjeta no usa
    // `MediaQuery` ni umbrales propios. Tampoco puede meter un `LayoutBuilder`
    // aquí: este subárbol vive bajo un `SliverFillRemaining` que pide alturas
    // intrínsecas y el `LayoutBuilder` no las soporta.
    final topeIlustracion =
        widget.topeIlustracion ?? _topeIlustracionPorDefecto;

    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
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
            color: XoloyColors.desertLichen,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: abierta ? XoloyColors.canyonRust : XoloyColors.adobeRidge,
              width: abierta ? 2 : 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: XoloyColors.canyonRust.withValues(
                  alpha: abierta ? 0.26 : 0.10,
                ),
                blurRadius: abierta ? 18 : 10,
                offset: Offset(0, abierta ? 8 : 4),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: _alternar,
              onFocusChange: (foco) => setState(() => _foco = foco),
              borderRadius: BorderRadius.circular(20),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _TituloRelieve(widget.titulo),
                    const SizedBox(height: 10),
                    // Flexible: al recibir más alto de la tarjeta, la
                    // ilustración crece (hasta [topeIlustracion]) y respira
                    // alrededor; al abrirse el detalle, encoge para hacerle
                    // sitio en vez de desbordar o empujar scroll.
                    //
                    // Stack con el único hijo posicionado: la ilustración es
                    // decorativa y no debe aportar alto intrínseco. Un Stack
                    // ignora sus hijos posicionados al calcular intrinsics, así
                    // que el tope no infla la altura mínima que consulta el
                    // `SliverFillRemaining` de la pantalla (antes, con
                    // métricas de fuente más altas, eso podía abrir scroll).
                    Expanded(
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Positioned.fill(
                            child: Center(
                              child: ConstrainedBox(
                                constraints: BoxConstraints(
                                  maxWidth: topeIlustracion,
                                  maxHeight: topeIlustracion,
                                ),
                                // SizedBox.expand: sin esto la imagen se queda
                                // en su tamaño natural y deja aire muerto
                                // alrededor; así ocupa todo el hueco que le
                                // cede la tarjeta (hasta el tope) y el interior
                                // no se ve vacío.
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
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    _LineaAcento(abierta: abierta),
                    const SizedBox(height: 12),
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
                    _Detalle(
                      abierta: abierta,
                      puntos: widget.puntos,
                      etiqueta: widget.etiquetaAccion,
                      onAbrir: widget.onAbrir,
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
}

/// Título en mayúsculas con un relieve de doble capa: una sombra dura en
/// adobeRidge desplazada 1.4px, sin blur, sobre el texto en paintedMesa.
class _TituloRelieve extends StatelessWidget {
  final String titulo;
  const _TituloRelieve(this.titulo);

  @override
  Widget build(BuildContext context) {
    return Text(
      titulo.toUpperCase(),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        color: XoloyColors.paintedMesa,
        fontSize: 17,
        fontWeight: FontWeight.w800,
        height: 1.15,
        letterSpacing: 0.8,
        shadows: [
          Shadow(
            color: XoloyColors.adobeRidge.withValues(alpha: 0.55),
            offset: const Offset(1.4, 1.4),
            blurRadius: 0,
          ),
        ],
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

/// Zona que se expande: lista de puntos con checks y la acción opcional.
class _Detalle extends StatelessWidget {
  final bool abierta;
  final List<String> puntos;
  final String? etiqueta;
  final VoidCallback? onAbrir;

  const _Detalle({
    required this.abierta,
    required this.puntos,
    this.etiqueta,
    this.onAbrir,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedSize(
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: abierta
          ? Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final punto in puntos) _Punto(texto: punto),
                  if (onAbrir != null) ...[
                    const SizedBox(height: 10),
                    ElevatedButton(
                      onPressed: onAbrir,
                      // Ancho acotado: el tema usa Size.fromHeight(52), que
                      // reventaría si la tarjeta recibiera ancho ilimitado.
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(64, 52),
                      ),
                      child: Text(etiqueta ?? 'Abrir'),
                    ),
                  ],
                ],
              ),
            )
          : const SizedBox.shrink(),
    );
  }
}

class _Punto extends StatelessWidget {
  final String texto;
  const _Punto({required this.texto});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.check_rounded,
            size: 20,
            color: XoloyColors.sagebrush,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              texto,
              style: const TextStyle(
                color: XoloyColors.textoOscuro,
                fontSize: 15,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

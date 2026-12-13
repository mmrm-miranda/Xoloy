import 'package:flutter/material.dart';
import '../theme/xoloy_colors.dart';

/// Pie de página al final del scroll de las pantallas de inicio.
/// Marca Xoloy, beneficio CoDi/Pey, accesos para cambiar de modo y
/// abrir el mapa, más el aviso de demo. Va siempre al final del
/// contenido (nunca flotando); la flecha superior señala la caja.
class XoloyFooter extends StatelessWidget {
  /// true si la pantalla actual está en modo Tienda/POS.
  final bool esTienda;

  /// Ancho real disponible, decidido por quien lo coloca (su LayoutBuilder).
  /// Si es null se deduce de MediaQuery. Se inyecta para que el corte no
  /// dependa de MediaQuery, que en tests no refleja el tamaño del lienzo.
  final bool? esAncho;

  /// Ancho real disponible en px, si el contenedor lo conoce. Con este dato el
  /// pie distingue el rango intermedio (720–1100) de escritorio; sin él se
  /// mantiene la decisión booleana de [esAncho].
  final double? ancho;

  /// Cambia entre modo Usuario y modo Tienda.
  /// Cada pantalla define aquí su propia navegación.
  final VoidCallback onCambiarModo;

  /// Abre el mapa de negocios.
  final VoidCallback onMapa;

  const XoloyFooter({
    super.key,
    required this.esTienda,
    required this.onCambiarModo,
    required this.onMapa,
    this.esAncho,
    this.ancho,
  });

  /// Por debajo de este ancho el pie usa la variante móvil, apilada.
  static const double corteMovil = 720;

  /// Desde este ancho el pie vuelve a una sola fila (marca, aviso y accesos).
  static const double corteAncho = 1100;

  @override
  Widget build(BuildContext context) {
    final anchoReal = ancho;
    final filas = anchoReal != null
        ? anchoReal >= corteMovil
        : (esAncho ?? MediaQuery.sizeOf(context).width >= corteMovil);
    // Solo con el ancho real se detecta el rango intermedio: en él la fila
    // única de escritorio no cabe y el pie se dispara de alto (238px a 900).
    final esIntermedio =
        anchoReal != null && filas && anchoReal < corteAncho;

    final paddingH = esIntermedio ? 24.0 : (filas ? 40.0 : 20.0);

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: XoloyColors.paintedMesa,
        border: Border(top: BorderSide(color: XoloyColors.adobeRidge, width: 2)),
      ),
      // Franja inferior: deja libre el FAB "Xolito" (pastilla de 56px más su
      // margen de 16) para que no tape ni la tarjeta ni el aviso del pie.
      padding: EdgeInsets.fromLTRB(paddingH, 4, paddingH, 72),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(
          horizontal: esIntermedio ? 16 : (filas ? 24 : 16),
          vertical: esIntermedio ? 6 : 8,
        ),
        decoration: BoxDecoration(
          color: XoloyColors.desertBloom,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: XoloyColors.adobeRidge, width: 2),
        ),
        child: esIntermedio
            ? _contenidoIntermedio()
            : (filas ? _contenidoAncho() : _contenidoMovil()),
      ),
    );
  }

  /// Dos filas controladas para 720–1100 px: título y accesos arriba; tagline
  /// de la marca y aviso de demo abajo, repartidos a lo ancho.
  ///
  /// La fila única de escritorio reparte el ancho con flex 7/3; en este rango
  /// eso parte el tagline y el aviso en varias líneas y el pie crecía a 238px
  /// (478px a 720). Aquí la marca conserva su título en una línea, los accesos
  /// no se comprimen, el tagline recibe media fila y el aviso sigue visible.
  Widget _contenidoIntermedio() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: _tituloMarca()),
            const SizedBox(width: 16),
            _accesos(),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(child: _tagline()),
            const SizedBox(width: 16),
            Expanded(child: _aviso()),
          ],
        ),
      ],
    );
  }

  /// Una sola fila: marca, aviso y accesos. Así el pie mide ~160px y a
  /// 1366x768 no empuja scroll. El aviso va al centro, lejos del FAB, que
  /// vive abajo a la derecha.
  Widget _contenidoAncho() {
    return Row(
      children: [
        Expanded(flex: 7, child: _marca()),
        const SizedBox(width: 24),
        Expanded(flex: 3, child: Center(child: _aviso())),
        const SizedBox(width: 24),
        _accesos(),
      ],
    );
  }

  Widget _contenidoMovil() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _marca(centrado: true),
        const SizedBox(height: 10),
        _accesos(centrado: true),
        const SizedBox(height: 10),
        Container(height: 1, color: XoloyColors.adobeRidge.withValues(alpha: 0.4)),
        const SizedBox(height: 8),
        _aviso(),
      ],
    );
  }

  Widget _marca({bool centrado = false}) {
    return Column(
      crossAxisAlignment: centrado ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      children: [
        _tituloMarca(centrado: centrado),
        const SizedBox(height: 4),
        _tagline(centrado: centrado),
      ],
    );
  }

  Widget _tituloMarca({bool centrado = false}) {
    return Text(
      'Xoloy',
      textAlign: centrado ? TextAlign.center : TextAlign.left,
      style: const TextStyle(
        color: XoloyColors.paintedMesa,
        fontSize: 26,
        fontWeight: FontWeight.w800,
        letterSpacing: 0.5,
        height: 1.0,
      ),
    );
  }

  Widget _tagline({bool centrado = false}) {
    return Text(
      'Cobros CoDi sin comisión con Pey',
      textAlign: centrado ? TextAlign.center : TextAlign.left,
      style: const TextStyle(
        color: XoloyColors.adobeRidge,
        fontSize: 16,
        height: 1.2,
      ),
    );
  }

  Widget _accesos({bool centrado = false}) {
    // Los dos botones comparten estilo; se construye una vez.
    final estilo = OutlinedButton.styleFrom(
      foregroundColor: XoloyColors.paintedMesa,
      side: const BorderSide(color: XoloyColors.paintedMesa, width: 1.5),
      minimumSize: const Size(64, 52),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
    );

    return Wrap(
      spacing: 12,
      runSpacing: 8,
      alignment: centrado ? WrapAlignment.center : WrapAlignment.end,
      children: [
        OutlinedButton.icon(
          onPressed: onCambiarModo,
          icon: Icon(
            esTienda ? Icons.person_outline : Icons.storefront_outlined,
            size: 20,
          ),
          label: Text(esTienda ? 'Cambiar a Usuario' : 'Cambiar a Tienda'),
          style: estilo,
        ),
        OutlinedButton.icon(
          onPressed: onMapa,
          icon: const Icon(Icons.map_outlined, size: 20),
          label: const Text('Mapa'),
          style: estilo,
        ),
      ],
    );
  }

  Widget _aviso() {
    return const Text(
      'Versión demo · Los datos son de ejemplo',
      textAlign: TextAlign.center,
      style: TextStyle(color: XoloyColors.grisXolo, fontSize: 13),
    );
  }
}

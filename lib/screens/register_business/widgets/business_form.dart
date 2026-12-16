import 'package:flutter/material.dart';
import '../../../core/theme/xoloy_colors.dart';

class TipoNegocio {
  final String nombre;
  final String? asset;
  final IconData icono;
  const TipoNegocio(this.nombre, {this.asset, required this.icono});
}

/// Categorías alineadas a los módulos del panel de tienda.
/// Gastronomía no tiene asset `_t`, así que va con ícono.
const List<TipoNegocio> tiposNegocio = [
  TipoNegocio('Almacén', asset: 'assets/almacen_t.png', icono: Icons.inventory_2_outlined),
  TipoNegocio('Miscelánea', asset: 'assets/miselania_t.png', icono: Icons.shopping_bag_outlined),
  TipoNegocio('Manualidades', asset: 'assets/manualidades_t.png', icono: Icons.brush_outlined),
  TipoNegocio('Repostería', asset: 'assets/repostero_t.png', icono: Icons.cake_outlined),
  TipoNegocio('Gastronomía', icono: Icons.restaurant_outlined),
  TipoNegocio('Servicios', asset: 'assets/servicios_t.png', icono: Icons.build_outlined),
  TipoNegocio('Reparto', asset: 'assets/repartidor_t.png', icono: Icons.delivery_dining_outlined),
];

class BusinessForm extends StatelessWidget {
  final TextEditingController nombreController;
  final TextEditingController whatsappController;
  final TextEditingController direccionController;
  final String? tipoSeleccionado;
  final ValueChanged<String> onTipoChanged;
  final VoidCallback? onGetLocation;
  final bool ubicacionCargando;

  const BusinessForm({
    super.key,
    required this.nombreController,
    required this.whatsappController,
    required this.direccionController,
    required this.tipoSeleccionado,
    required this.onTipoChanged,
    this.onGetLocation,
    this.ubicacionCargando = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _etiqueta('Nombre del negocio'),
          TextField(
            controller: nombreController,
            maxLength: 80,
            textCapitalization: TextCapitalization.words,
            style: const TextStyle(fontSize: 16, color: XoloyColors.textoOscuro),
            decoration: const InputDecoration(
              hintText: 'Ej. Tortillería La Güera',
              counterText: '',
            ),
          ),
          const SizedBox(height: 22),
          _etiqueta('¿Qué vendes?'),
          const Text(
            'Elige la categoría que más se parezca a tu negocio.',
            style: TextStyle(
              fontSize: 15,
              color: XoloyColors.adobeRidge,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, limits) {
              final columnas = limits.maxWidth >= 600 ? 4 : 2;
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: tiposNegocio.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columnas,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 1.25,
                ),
                itemBuilder: (_, i) => _TipoTile(
                  tipo: tiposNegocio[i],
                  seleccionado: tipoSeleccionado == tiposNegocio[i].nombre,
                  onTap: () => onTipoChanged(tiposNegocio[i].nombre),
                ),
              );
            },
          ),
          const SizedBox(height: 22),
          _etiqueta('WhatsApp del negocio'),
          TextField(
            controller: whatsappController,
            maxLength: 20,
            keyboardType: TextInputType.phone,
            style: const TextStyle(fontSize: 16, color: XoloyColors.textoOscuro),
            decoration: const InputDecoration(
              hintText: 'Ej. 618 123 4567',
              helperText: 'Por aquí te llegan las cotizaciones y los pedidos. Es obligatorio.',
              helperMaxLines: 2,
              counterText: '',
            ),
          ),
          const SizedBox(height: 22),
          _etiqueta('Dirección (opcional)'),
          TextField(
            controller: direccionController,
            maxLength: 160,
            style: const TextStyle(fontSize: 16, color: XoloyColors.textoOscuro),
            decoration: InputDecoration(
              hintText: 'Calle, número, colonia',
              counterText: '',
              suffixIcon: ubicacionCargando
                  ? const Padding(
                      padding: EdgeInsets.all(14),
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: XoloyColors.paintedMesa,
                        ),
                      ),
                    )
                  : Semantics(
                      button: true,
                      label: 'Usar mi ubicación',
                      child: GestureDetector(
                        onTap: onGetLocation,
                        child: Container(
                          margin: const EdgeInsets.all(8),
                          width: 32,
                          decoration: BoxDecoration(
                            color: XoloyColors.paintedMesa,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.my_location,
                            color: XoloyColors.desertBloom,
                            size: 18,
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

  Widget _etiqueta(String texto) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(
          texto,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: XoloyColors.textoOscuro,
          ),
        ),
      );
}

class _TipoTile extends StatefulWidget {
  final TipoNegocio tipo;
  final bool seleccionado;
  final VoidCallback onTap;

  const _TipoTile({
    required this.tipo,
    required this.seleccionado,
    required this.onTap,
  });

  @override
  State<_TipoTile> createState() => _TipoTileState();
}

class _TipoTileState extends State<_TipoTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final resaltado = widget.seleccionado || _hovered;

    return Semantics(
      button: true,
      selected: widget.seleccionado,
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: widget.seleccionado
                  ? XoloyColors.sunbakedClay
                  : _hovered
                      ? XoloyColors.desertOasis
                      : XoloyColors.tarjetaClara,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: resaltado ? XoloyColors.canyonRust : XoloyColors.desertLichen,
                width: widget.seleccionado ? 2 : 1.5,
              ),
            ),
            child: Stack(
              children: [
                Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      widget.tipo.asset == null
                          ? Icon(
                              widget.tipo.icono,
                              size: 34,
                              color: XoloyColors.paintedMesa,
                            )
                          : Image.asset(
                              widget.tipo.asset!,
                              width: 40,
                              height: 40,
                              fit: BoxFit.contain,
                              errorBuilder: (_, _, _) => Icon(
                                widget.tipo.icono,
                                size: 34,
                                color: XoloyColors.paintedMesa,
                              ),
                            ),
                      const SizedBox(height: 6),
                      Text(
                        widget.tipo.nombre,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: XoloyColors.textoOscuro,
                          height: 1.2,
                        ),
                      ),
                    ],
                  ),
                ),
                if (widget.seleccionado)
                  const Positioned(
                    top: 0,
                    right: 0,
                    child: Icon(
                      Icons.check_circle_rounded,
                      size: 20,
                      color: XoloyColors.canyonRust,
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

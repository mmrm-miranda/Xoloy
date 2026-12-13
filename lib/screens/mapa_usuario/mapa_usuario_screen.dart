import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../core/theme/xoloy_colors.dart';

class MapaUsuarioScreen extends StatefulWidget {
  const MapaUsuarioScreen({super.key});

  @override
  State<MapaUsuarioScreen> createState() => _MapaUsuarioScreenState();
}

class _MapaUsuarioScreenState extends State<MapaUsuarioScreen> {
  static const LatLng _center = LatLng(24.0277, -104.6532);
  String _filtroActivo = 'Todos';
  String? _marcadorSeleccionado;

  static const _filtros = ['Todos', 'Gastronomía', 'Servicios', 'Compras', 'Artesanías'];

  // Marcadores de demo — reemplazar con Supabase
  static const _negociosDemo = [
    _NegocioDemo(id: 's1', punto: LatLng(24.0280, -104.6530), nombre: 'Café de Olla', categoria: 'Gastronomía'),
    _NegocioDemo(id: 's2', punto: LatLng(24.0265, -104.6545), nombre: 'Artesanías El Alacrán', categoria: 'Artesanías'),
    _NegocioDemo(id: 's3', punto: LatLng(24.0290, -104.6520), nombre: 'Gorditas Doña Ale', categoria: 'Gastronomía'),
  ];

  List<Marker> _crearMarcadores() {
    return [
      for (final negocio in _negociosDemo)
        Marker(
          point: negocio.punto,
          width: 170,
          height: 120,
          alignment: Alignment.bottomCenter,
          child: Align(
            alignment: Alignment.bottomCenter,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => setState(() {
                _marcadorSeleccionado =
                    _marcadorSeleccionado == negocio.id ? null : negocio.id;
              }),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_marcadorSeleccionado == negocio.id) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: XoloyColors.tarjetaClara,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: XoloyColors.desertLichen),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            negocio.nombre,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: XoloyColors.textoOscuro,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            negocio.categoria,
                            style: const TextStyle(color: XoloyColors.grisXolo, fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 4),
                  ],
                  const Icon(Icons.place_rounded, color: XoloyColors.canyonRust, size: 36),
                ],
              ),
            ),
          ),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // ── Mapa ───────────────────────────────────────────────────────────
          FlutterMap(
            options: MapOptions(
              initialCenter: _center,
              initialZoom: 14.0,
              onTap: (_, _) => setState(() => _marcadorSeleccionado = null),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'mx.xoloy.app',
              ),
              MarkerLayer(markers: _crearMarcadores()),
              SimpleAttributionLayer.singleLink(
                text: '© OpenStreetMap contributors',
                alignment: Alignment.bottomLeft,
              ),
            ],
          ),

          // ── Header sobre mapa ──────────────────────────────────────────────
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              color: XoloyColors.paintedMesa,
              padding: EdgeInsets.only(
                top: MediaQuery.of(context).padding.top + 8,
                bottom: 10,
                left: 8,
                right: 16,
              ),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back_rounded, color: XoloyColors.desertBloom),
                    onPressed: () => Navigator.pop(context),
                  ),
                  Expanded(
                    child: TextField(
                      style: const TextStyle(color: XoloyColors.textoOscuro, fontSize: 15),
                      decoration: InputDecoration(
                        hintText: 'Buscar negocios locales...',
                        hintStyle: const TextStyle(color: XoloyColors.grisXolo),
                        prefixIcon: Padding(
                          padding: const EdgeInsets.all(10),
                          child: Image.asset('assets/lupa.png', width: 20,
                              errorBuilder: (_, __, ___) => const Icon(Icons.search, color: XoloyColors.paintedMesa)),
                        ),
                        filled: true,
                        fillColor: XoloyColors.desertBloom,
                        contentPadding: const EdgeInsets.symmetric(vertical: 10),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Filtros de categoría ───────────────────────────────────────────
          Positioned(
            top: MediaQuery.of(context).padding.top + 68,
            left: 0,
            right: 0,
            child: SizedBox(
              height: 42,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _filtros.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final activo = _filtros[i] == _filtroActivo;
                  return FilterChip(
                    label: Text(_filtros[i]),
                    selected: activo,
                    onSelected: (_) => setState(() => _filtroActivo = _filtros[i]),
                    backgroundColor: XoloyColors.desertBloom,
                    selectedColor: XoloyColors.canyonRust,
                    labelStyle: TextStyle(
                      color: activo ? XoloyColors.desertBloom : XoloyColors.paintedMesa,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                    side: BorderSide(color: activo ? XoloyColors.canyonRust : XoloyColors.adobeRidge, width: 1.5),
                    shape: const StadiumBorder(),
                    showCheckmark: false,
                  );
                },
              ),
            ),
          ),
        ],
      ),

      floatingActionButton: FloatingActionButton(
        onPressed: () {},
        backgroundColor: XoloyColors.canyonRust,
        foregroundColor: XoloyColors.desertBloom,
        child: const Icon(Icons.my_location_rounded),
      ),
    );
  }
}

class _NegocioDemo {
  final String id;
  final LatLng punto;
  final String nombre;
  final String categoria;
  const _NegocioDemo({
    required this.id,
    required this.punto,
    required this.nombre,
    required this.categoria,
  });
}

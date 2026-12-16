import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:xoloy/core/theme/xoloy_colors.dart';
import '../chat_screen.dart';
import '../negocio/negocio_screen.dart';

class RecommendationsScreen extends StatefulWidget {
  const RecommendationsScreen({super.key});

  @override
  State<RecommendationsScreen> createState() => _RecommendationsScreenState();
}

class _RecommendationsScreenState extends State<RecommendationsScreen> {
  static const LatLng _defaultCenter = LatLng(24.0277, -104.6532);
  LatLng? _userLocation;
  List<Marker> _markers = [];
  List<Map<String, dynamic>> _nearbyBusinesses = [];
  bool _loading = true;
  bool _myLocationEnabled = false;

  /// "Todos" + las categorías reales de los negocios cargados (no una lista
  /// fija inventada): así el filtro siempre coincide con lo que hay en
  /// Supabase, aunque se agreguen negocios de categorías nuevas.
  List<String> _filtros = const ['Todos'];
  String _filtroActivo = 'Todos';

  /// Texto del buscador; filtra por nombre y descripción, sin importar
  /// acentos/mayúsculas (mismo criterio que el buscador de Home Usuario).
  String _consulta = '';
  final TextEditingController _buscadorController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _initData();
  }

  @override
  void dispose() {
    _buscadorController.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> get _negociosFiltrados {
    final consulta = _sinTildes(_consulta.trim());
    return _nearbyBusinesses.where((negocio) {
      final categoria = negocio['category_id'] as String? ?? '';
      if (_filtroActivo != 'Todos' && categoria != _filtroActivo) {
        return false;
      }
      if (consulta.isEmpty) return true;
      final nombre = negocio['name'] as String? ?? '';
      final descripcion = negocio['description'] as String? ?? '';
      return _sinTildes('$nombre $descripcion').contains(consulta);
    }).toList();
  }

  Future<void> _initData() async {
    await _determinePosition();
    await _fetchBusinesses();
  }

  Future<void> _determinePosition() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      _setDefaultLocation();
      return;
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        _setDefaultLocation();
        return;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      _setDefaultLocation();
      return;
    }

    try {
      Position position = await Geolocator.getCurrentPosition();
      if (mounted) {
        setState(() {
          _userLocation = LatLng(position.latitude, position.longitude);
          _myLocationEnabled = true;
        });
      }
    } catch (e) {
      _setDefaultLocation();
    }
  }

  void _setDefaultLocation() {
    if (mounted) {
      setState(() {
        _userLocation = _defaultCenter;
        _myLocationEnabled = false;
      });
    }
  }

  Future<void> _fetchBusinesses() async {
    try {
      final filas = await Supabase.instance.client
          .from('empresas')
          .select(
            'id, nombre, descripcion, categoria_principal, latitud, longitud',
          )
          .order('nombre');

      final negocios = filas
          .map<Map<String, dynamic>>(
            (fila) => {
              'id': fila['id'],
              'name': fila['nombre'],
              'description': fila['descripcion'],
              'category_id': fila['categoria_principal'],
            },
          )
          .toList();

      final marcadores = filas
          .where((fila) => fila['latitud'] != null && fila['longitud'] != null)
          .map<Marker>(
            (fila) => Marker(
              point: LatLng(
                (fila['latitud'] as num).toDouble(),
                (fila['longitud'] as num).toDouble(),
              ),
              width: 36,
              height: 36,
              child: const Icon(
                Icons.storefront,
                color: XoloyColors.canyonRust,
              ),
            ),
          )
          .toList();

      final categorias =
          negocios
              .map((negocio) => negocio['category_id'] as String?)
              .whereType<String>()
              .where((categoria) => categoria.isNotEmpty)
              .toSet()
              .toList()
            ..sort();

      if (mounted) {
        setState(() {
          _nearbyBusinesses = negocios;
          _markers = marcadores;
          _filtros = ['Todos', ...categorias];
          _loading = false;
        });
      }
    } catch (e) {
      debugPrint('Error cargando negocios desde Supabase: $e');
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  Widget _buildHeader() {
    return Container(
      color: XoloyColors.paintedMesa,
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 8,
        left: 16,
        right: 16,
        bottom: 16,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: const [
              Text(
                '9:41',
                style: TextStyle(
                  color: XoloyColors.desertBloom,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                'Tu zona',
                style: TextStyle(
                  color: XoloyColors.desertBloom,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: XoloyColors.desertOasis,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.arrow_back,
                    color: XoloyColors.paintedMesa,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              const Text(
                'Cerca de ti',
                style: TextStyle(
                  color: XoloyColors.desertBloom,
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            height: 46,
            decoration: BoxDecoration(
              color: XoloyColors.desertBloom.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: TextField(
              controller: _buscadorController,
              onChanged: (valor) => setState(() => _consulta = valor),
              style: const TextStyle(color: XoloyColors.desertBloom),
              decoration: InputDecoration(
                hintText: 'Buscar negocio o producto...',
                hintStyle: const TextStyle(color: XoloyColors.desertOasis),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                border: InputBorder.none,
                suffixIcon: _consulta.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Limpiar búsqueda',
                        icon: const Icon(
                          Icons.close_rounded,
                          color: XoloyColors.desertOasis,
                        ),
                        onPressed: () {
                          _buscadorController.clear();
                          setState(() => _consulta = '');
                        },
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilters() {
    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(vertical: 12),
      color: XoloyColors.tarjetaClara,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _filtros.length,
        itemBuilder: (context, index) {
          final filtro = _filtros[index];
          final isSelected = _filtroActivo == filtro;
          return GestureDetector(
            onTap: () => setState(() => _filtroActivo = filtro),
            child: Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected
                    ? XoloyColors.canyonRust
                    : XoloyColors.tarjetaClara,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isSelected
                      ? XoloyColors.canyonRust
                      : XoloyColors.desertLichen,
                ),
              ),
              child: Text(
                filtro,
                style: TextStyle(
                  color: isSelected
                      ? XoloyColors.desertBloom
                      : XoloyColors.paintedMesa,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  List<Marker> _crearMarcadores() {
    return [
      ..._markers,
      // Punto azul con la ubicación del usuario (equivale a myLocationEnabled)
      if (_myLocationEnabled && _userLocation != null)
        Marker(
          point: _userLocation!,
          width: 18,
          height: 18,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.blue,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 3),
            ),
          ),
        ),
    ];
  }

  Widget _buildMap() {
    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.30,
      child: _userLocation == null
          ? const Center(
              child: CircularProgressIndicator(color: XoloyColors.canyonRust),
            )
          : FlutterMap(
              options: MapOptions(
                initialCenter: _userLocation!,
                initialZoom: 14.5,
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
    );
  }

  Widget _buildBusinessList() {
    final negocios = _negociosFiltrados;
    final hayBusqueda = _consulta.trim().isNotEmpty || _filtroActivo != 'Todos';

    return Expanded(
      child: Container(
        color: XoloyColors.desertBloom,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 12),
              child: Text(
                'Recomendados cerca de ti',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: XoloyColors.textoOscuro,
                ),
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: XoloyColors.canyonRust,
                      ),
                    )
                  : negocios.isEmpty
                  ? Center(
                      child: Text(
                        hayBusqueda
                            ? 'Sin resultados para «${_consulta.trim()}».'
                            : 'No se encontraron negocios cercanos.',
                        style: const TextStyle(color: XoloyColors.grisXolo),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.only(
                        left: 16,
                        right: 16,
                        bottom: 80,
                      ),
                      itemCount: negocios.length,
                      itemBuilder: (context, index) {
                        final business = negocios[index];
                        return _buildBusinessCard(business);
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBusinessCard(Map<String, dynamic> business) {
    final empresaId = business['id'] as String?;
    final logoUrl = business['logo_url'];
    final name = business['name'] ?? 'Negocio';
    final desc = business['description'] ?? 'Descripción no disponible';
    final category = business['category_id'] ?? 'Categoría';

    return GestureDetector(
      onTap: empresaId == null
          ? null
          : () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => NegocioScreen(empresaId: empresaId),
              ),
            ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: XoloyColors.tarjetaClara,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: XoloyColors.desertLichen, width: 1),
          boxShadow: [
            BoxShadow(
              color: XoloyColors.adobeRidge.withValues(alpha: 0.08),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: XoloyColors.desertBloom,
                borderRadius: BorderRadius.circular(12),
                image: logoUrl != null
                    ? DecorationImage(
                        image: NetworkImage(logoUrl),
                        fit: BoxFit.cover,
                      )
                    : null,
              ),
              child: logoUrl == null
                  ? const Icon(
                      Icons.storefront,
                      color: XoloyColors.canyonRust,
                      size: 30,
                    )
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: XoloyColors.textoOscuro,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    desc,
                    style: const TextStyle(
                      color: XoloyColors.grisXolo,
                      fontSize: 12,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: XoloyColors.sunbakedClay.withValues(alpha: 0.4),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      category,
                      style: const TextStyle(
                        color: XoloyColors.paintedMesa,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: const [
                Text(
                  '180 m',
                  style: TextStyle(
                    color: XoloyColors.paintedMesa,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 4),
                Row(
                  children: [
                    Text(
                      '4.8',
                      style: TextStyle(
                        color: XoloyColors.sagebrush,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Icon(Icons.star, color: XoloyColors.sagebrush, size: 14),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: XoloyColors.desertBloom,
      body: Column(
        children: [
          _buildHeader(),
          _buildFilters(),
          _buildMap(),
          _buildBusinessList(),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ChatScreen()),
          );
        },
        backgroundColor: XoloyColors.canyonRust,
        child: const Icon(Icons.smart_toy, color: XoloyColors.desertBloom),
      ),
    );
  }
}

/// Quita acentos y pasa a minúsculas para comparar la búsqueda con el texto
/// que ve el usuario (mismo criterio que Home Usuario).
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

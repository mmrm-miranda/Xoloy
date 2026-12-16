import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../config/asistente_service.dart';
import '../../core/providers/empresa_activa_provider.dart';
import '../../core/theme/xoloy_colors.dart';
import '../../core/widgets/pago_confirmado.dart';
import '../negocio/pago_pedido_screen.dart';

/// Punto de venta real: vende del catálogo real de Supabase (no datos
/// inventados) y cobra con el mismo QR real de Pey que usa el pedido de
/// Usuario, con `origen: 'pos'`.
///
/// Necesita un negocio real seleccionado ([empresaActivaProvider]) — como
/// todavía no hay registro de negocio contra Supabase (eso es la fase de
/// autenticación, pieza aparte), se elige de la lista de negocios ya
/// cargados en vez de registrarse. Queda guardado en el dispositivo para
/// las próximas veces.
class PosScreen extends ConsumerStatefulWidget {
  const PosScreen({super.key});

  @override
  ConsumerState<PosScreen> createState() => _PosScreenState();
}

class _PosScreenState extends ConsumerState<PosScreen> {
  String? _empresaCatalogoCargado;
  List<Map<String, dynamic>> _categorias = [];
  List<Map<String, dynamic>> _productos = [];
  bool _cargandoCatalogo = false;
  final Map<String, ItemPedido> _carrito = {};

  Future<void> _cargarCatalogo(String empresaId) async {
    setState(() => _cargandoCatalogo = true);
    try {
      final cliente = Supabase.instance.client;
      final categorias = await cliente
          .from('categorias')
          .select()
          .eq('empresa_id', empresaId)
          .order('orden_visual');
      final productos = await cliente
          .from('productos')
          .select()
          .eq('empresa_id', empresaId)
          .eq('disponible', true)
          .order('orden_visual');
      if (!mounted) return;
      setState(() {
        _categorias = List<Map<String, dynamic>>.from(categorias);
        _productos = List<Map<String, dynamic>>.from(productos);
        _empresaCatalogoCargado = empresaId;
        _cargandoCatalogo = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _cargandoCatalogo = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo cargar el catálogo.')),
      );
    }
  }

  void _agregarAlCarrito(Map<String, dynamic> producto) {
    final id = producto['id'] as String;
    final precio = (producto['precio_mxn'] as num).toDouble();
    final actual = _carrito[id];
    final nuevaCantidad = (actual?.cantidad ?? 0) + 1;
    setState(() {
      _carrito[id] = ItemPedido(
        productoId: id,
        nombre: producto['nombre'] as String,
        cantidad: nuevaCantidad,
        precioUnitario: precio,
        subtotal: precio * nuevaCantidad,
      );
    });
  }

  void _quitarDelCarrito(String productoId) {
    final actual = _carrito[productoId];
    if (actual == null) return;
    setState(() {
      if (actual.cantidad <= 1) {
        _carrito.remove(productoId);
      } else {
        final precio = actual.precioUnitario;
        final nuevaCantidad = actual.cantidad - 1;
        _carrito[productoId] = ItemPedido(
          productoId: productoId,
          nombre: actual.nombre,
          cantidad: nuevaCantidad,
          precioUnitario: precio,
          subtotal: precio * nuevaCantidad,
        );
      }
    });
  }

  double get _total =>
      _carrito.values.fold(0, (suma, item) => suma + item.subtotal);

  @override
  Widget build(BuildContext context) {
    final empresa = ref.watch(empresaActivaProvider);

    if (empresa == null) {
      return const Scaffold(
        backgroundColor: XoloyColors.desertBloom,
        body: SafeArea(child: _SelectorNegocio()),
      );
    }

    if (_empresaCatalogoCargado != empresa.id && !_cargandoCatalogo) {
      // Dispara la carga fuera de build (no durante), en el siguiente frame.
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _cargarCatalogo(empresa.id),
      );
    }

    return Scaffold(
      backgroundColor: XoloyColors.desertBloom,
      appBar: AppBar(
        title: Text('Vender · ${empresa.nombre}'),
        actions: [
          IconButton(
            tooltip: 'Cambiar de negocio',
            icon: const Icon(Icons.swap_horiz_rounded),
            onPressed: () {
              setState(() {
                _carrito.clear();
                _empresaCatalogoCargado = null;
              });
              ref.read(empresaActivaProvider.notifier).limpiar();
            },
          ),
        ],
      ),
      body: _cargandoCatalogo
          ? const Center(
              child: CircularProgressIndicator(color: XoloyColors.canyonRust),
            )
          : _categorias.isEmpty && _productos.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Este negocio todavía no tiene catálogo cargado en Supabase.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: XoloyColors.grisXolo),
                ),
              ),
            )
          : Column(
              children: [
                Expanded(child: _listaCatalogo()),
                if (_carrito.isNotEmpty) _resumenVenta(),
              ],
            ),
    );
  }

  Widget _listaCatalogo() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      children: [
        for (final categoria in _categorias) ...[
          Text(
            categoria['nombre'] as String,
            style: const TextStyle(
              color: XoloyColors.paintedMesa,
              fontWeight: FontWeight.w800,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 6),
          for (final producto in _productos.where(
            (p) => p['categoria_id'] == categoria['id'],
          ))
            _FilaVenta(
              producto: producto,
              cantidadEnCarrito: _carrito[producto['id']]?.cantidad ?? 0,
              onAgregar: () => _agregarAlCarrito(producto),
              onQuitar: () => _quitarDelCarrito(producto['id'] as String),
            ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }

  Widget _resumenVenta() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: const BoxDecoration(
        color: XoloyColors.paintedMesa,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: Text(
                '${_carrito.length} producto(s) · ${formatearPesos(_total)}',
                style: const TextStyle(
                  color: XoloyColors.desertBloom,
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
            ),
            ElevatedButton.icon(
              onPressed: () {
                final empresa = ref.read(empresaActivaProvider)!;
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => PagoPedidoScreen(
                      empresaId: empresa.id,
                      nombreNegocio: empresa.nombre,
                      items: _carrito.values.toList(),
                      total: _total,
                      origen: 'pos',
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.qr_code_rounded, size: 18),
              label: const Text('Cobrar'),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilaVenta extends StatelessWidget {
  const _FilaVenta({
    required this.producto,
    required this.cantidadEnCarrito,
    required this.onAgregar,
    required this.onQuitar,
  });

  final Map<String, dynamic> producto;
  final int cantidadEnCarrito;
  final VoidCallback onAgregar;
  final VoidCallback onQuitar;

  @override
  Widget build(BuildContext context) {
    final precio = (producto['precio_mxn'] as num).toDouble();

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: XoloyColors.tarjetaClara,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: XoloyColors.desertLichen, width: 1),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  producto['nombre'] as String,
                  style: const TextStyle(
                    color: XoloyColors.textoOscuro,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                Text(
                  formatearPesos(precio),
                  style: const TextStyle(
                    color: XoloyColors.canyonRust,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          if (cantidadEnCarrito > 0) ...[
            IconButton(
              onPressed: onQuitar,
              icon: const Icon(
                Icons.remove_circle_outline,
                color: XoloyColors.grisXolo,
              ),
              visualDensity: VisualDensity.compact,
            ),
            Text(
              '$cantidadEnCarrito',
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
            ),
          ],
          IconButton(
            onPressed: onAgregar,
            icon: const Icon(Icons.add_circle, color: XoloyColors.canyonRust),
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }
}

/// Lista de negocios reales para elegir "mi negocio" mientras no exista
/// registro de negocio contra Supabase.
class _SelectorNegocio extends ConsumerStatefulWidget {
  const _SelectorNegocio();

  @override
  ConsumerState<_SelectorNegocio> createState() => _SelectorNegocioState();
}

class _SelectorNegocioState extends ConsumerState<_SelectorNegocio> {
  List<Map<String, dynamic>> _negocios = [];
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    try {
      final filas = await Supabase.instance.client
          .from('empresas')
          .select('id, nombre, categoria_principal')
          .order('nombre');
      if (!mounted) return;
      setState(() {
        _negocios = List<Map<String, dynamic>>.from(filas);
        _cargando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            '¿Qué negocio vas a operar?',
            style: TextStyle(
              color: XoloyColors.paintedMesa,
              fontWeight: FontWeight.w800,
              fontSize: 20,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Elige uno de los negocios ya cargados para vender de su catálogo real.',
            style: TextStyle(color: XoloyColors.grisXolo, fontSize: 13),
          ),
          const SizedBox(height: 20),
          if (_cargando)
            const Center(
              child: CircularProgressIndicator(color: XoloyColors.canyonRust),
            )
          else if (_negocios.isEmpty)
            const Text(
              'No hay negocios cargados todavía.',
              style: TextStyle(color: XoloyColors.grisXolo),
            )
          else
            Expanded(
              child: ListView.separated(
                itemCount: _negocios.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final negocio = _negocios[index];
                  return _TarjetaNegocio(
                    nombre: negocio['nombre'] as String,
                    categoria: negocio['categoria_principal'] as String? ?? '',
                    onTap: () => ref
                        .read(empresaActivaProvider.notifier)
                        .seleccionar(
                          EmpresaActiva(
                            id: negocio['id'] as String,
                            nombre: negocio['nombre'] as String,
                          ),
                        ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _TarjetaNegocio extends StatelessWidget {
  const _TarjetaNegocio({
    required this.nombre,
    required this.categoria,
    required this.onTap,
  });

  final String nombre;
  final String categoria;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: XoloyColors.tarjetaClara,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: XoloyColors.desertLichen, width: 1),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.storefront_rounded,
                color: XoloyColors.canyonRust,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      nombre,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    if (categoria.isNotEmpty)
                      Text(
                        categoria,
                        style: const TextStyle(
                          color: XoloyColors.grisXolo,
                          fontSize: 12,
                        ),
                      ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: XoloyColors.grisXolo,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

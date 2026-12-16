import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../config/asistente_service.dart';
import '../../config/catalogo_service.dart';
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
      // Se traen todos (no solo `disponible = true`): el negocio necesita
      // ver también lo que marcó como agotado para poder reactivarlo.
      final productos = await cliente
          .from('productos')
          .select()
          .eq('empresa_id', empresaId)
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

  /// Abre el formulario de alta/edición de producto en una hoja inferior.
  /// Sin [productoExistente] crea uno nuevo (y de paso una categoría si el
  /// negocio todavía no tiene ninguna); con uno, edita nombre/precio/
  /// disponibilidad.
  Future<void> _abrirFormularioProducto({
    Map<String, dynamic>? productoExistente,
  }) async {
    final empresa = ref.read(empresaActivaProvider);
    if (empresa == null) return;
    final guardado = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: XoloyColors.desertBloom,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _FormularioProducto(
        empresaId: empresa.id,
        categorias: _categorias,
        productoExistente: productoExistente,
      ),
    );
    if (guardado == true) {
      await _cargarCatalogo(empresa.id);
    }
  }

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
            tooltip: 'Agregar producto',
            icon: const Icon(Icons.add_box_rounded),
            onPressed: () => _abrirFormularioProducto(),
          ),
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
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Este negocio todavía no tiene catálogo cargado.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: XoloyColors.grisXolo),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: () => _abrirFormularioProducto(),
                      icon: const Icon(Icons.add_box_rounded, size: 18),
                      label: const Text('Agregar el primer producto'),
                    ),
                  ],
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
              onEditar: () =>
                  _abrirFormularioProducto(productoExistente: producto),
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
    required this.onEditar,
  });

  final Map<String, dynamic> producto;
  final int cantidadEnCarrito;
  final VoidCallback onAgregar;
  final VoidCallback onQuitar;
  final VoidCallback onEditar;

  @override
  Widget build(BuildContext context) {
    final precio = (producto['precio_mxn'] as num).toDouble();
    final disponible = producto['disponible'] as bool? ?? true;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: XoloyColors.tarjetaClara,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: XoloyColors.desertLichen, width: 1),
      ),
      child: Opacity(
        opacity: disponible ? 1 : 0.5,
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
                  Row(
                    children: [
                      Text(
                        formatearPesos(precio),
                        style: const TextStyle(
                          color: XoloyColors.canyonRust,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (!disponible) ...[
                        const SizedBox(width: 8),
                        const Text(
                          'No disponible',
                          style: TextStyle(
                            color: XoloyColors.grisXolo,
                            fontSize: 12,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: onEditar,
              icon: const Icon(
                Icons.edit_outlined,
                color: XoloyColors.grisXolo,
                size: 20,
              ),
              visualDensity: VisualDensity.compact,
            ),
            if (disponible) ...[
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
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
              ],
              IconButton(
                onPressed: onAgregar,
                icon: const Icon(
                  Icons.add_circle,
                  color: XoloyColors.canyonRust,
                ),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Alta/edición de un producto real: nombre, precio y disponibilidad; al
/// crear uno nuevo también permite elegir o crear la categoría. Escribe
/// contra el backend ([CatalogoService]), que guarda directo en la misma
/// base de Supabase que lee el cliente.
class _FormularioProducto extends StatefulWidget {
  const _FormularioProducto({
    required this.empresaId,
    required this.categorias,
    this.productoExistente,
  });

  final String empresaId;
  final List<Map<String, dynamic>> categorias;
  final Map<String, dynamic>? productoExistente;

  @override
  State<_FormularioProducto> createState() => _FormularioProductoState();
}

class _FormularioProductoState extends State<_FormularioProducto> {
  final _nombreCtrl = TextEditingController();
  final _precioCtrl = TextEditingController();
  final _categoriaNuevaCtrl = TextEditingController();
  String? _categoriaId;
  bool _nuevaCategoria = false;
  bool _disponible = true;
  bool _guardando = false;
  String? _error;

  bool get _esEdicion => widget.productoExistente != null;

  @override
  void initState() {
    super.initState();
    final producto = widget.productoExistente;
    if (producto != null) {
      _nombreCtrl.text = producto['nombre'] as String;
      _precioCtrl.text = (producto['precio_mxn'] as num).toString();
      _disponible = producto['disponible'] as bool? ?? true;
    } else if (widget.categorias.isNotEmpty) {
      _categoriaId = widget.categorias.first['id'] as String;
    } else {
      _nuevaCategoria = true;
    }
  }

  @override
  void dispose() {
    _nombreCtrl.dispose();
    _precioCtrl.dispose();
    _categoriaNuevaCtrl.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    final nombre = _nombreCtrl.text.trim();
    final precio = double.tryParse(
      _precioCtrl.text.trim().replaceAll(',', '.'),
    );
    if (nombre.length < 2 || precio == null || precio <= 0) {
      setState(() => _error = 'Revisa el nombre y el precio.');
      return;
    }

    setState(() {
      _guardando = true;
      _error = null;
    });

    if (_esEdicion) {
      final producto = widget.productoExistente!;
      final resultado = await CatalogoService().actualizarProducto(
        empresaId: widget.empresaId,
        productoId: producto['id'] as String,
        nombre: nombre,
        precioMxn: precio,
        disponible: _disponible,
      );
      if (!mounted) return;
      if (resultado == null) {
        setState(() {
          _guardando = false;
          _error = 'No se pudo guardar. Intenta de nuevo.';
        });
        return;
      }
      Navigator.pop(context, true);
      return;
    }

    var categoriaId = _categoriaId;
    if (_nuevaCategoria) {
      final nombreCategoria = _categoriaNuevaCtrl.text.trim();
      if (nombreCategoria.length < 2) {
        setState(() {
          _guardando = false;
          _error = 'Escribe el nombre de la categoría.';
        });
        return;
      }
      final categoria = await CatalogoService().crearCategoria(
        empresaId: widget.empresaId,
        nombre: nombreCategoria,
      );
      if (!mounted) return;
      if (categoria == null) {
        setState(() {
          _guardando = false;
          _error = 'No se pudo crear la categoría.';
        });
        return;
      }
      categoriaId = categoria['id'] as String;
    }

    if (categoriaId == null) {
      setState(() {
        _guardando = false;
        _error = 'Elige o crea una categoría.';
      });
      return;
    }

    final resultado = await CatalogoService().crearProducto(
      empresaId: widget.empresaId,
      categoriaId: categoriaId,
      nombre: nombre,
      precioMxn: precio,
    );
    if (!mounted) return;
    if (resultado == null) {
      setState(() {
        _guardando = false;
        _error = 'No se pudo crear el producto. Intenta de nuevo.';
      });
      return;
    }
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _esEdicion ? 'Editar producto' : 'Nuevo producto',
              style: const TextStyle(
                color: XoloyColors.paintedMesa,
                fontWeight: FontWeight.w800,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _nombreCtrl,
              decoration: const InputDecoration(
                labelText: 'Nombre del producto',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _precioCtrl,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Precio (MXN)',
                prefixText: r'$ ',
              ),
            ),
            if (!_esEdicion) ...[
              const SizedBox(height: 12),
              if (widget.categorias.isNotEmpty && !_nuevaCategoria) ...[
                DropdownButtonFormField<String>(
                  value: _categoriaId,
                  decoration: const InputDecoration(labelText: 'Categoría'),
                  items: [
                    for (final categoria in widget.categorias)
                      DropdownMenuItem(
                        value: categoria['id'] as String,
                        child: Text(categoria['nombre'] as String),
                      ),
                  ],
                  onChanged: (valor) => setState(() => _categoriaId = valor),
                ),
                TextButton(
                  onPressed: () => setState(() => _nuevaCategoria = true),
                  child: const Text('+ Nueva categoría'),
                ),
              ] else ...[
                TextField(
                  controller: _categoriaNuevaCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nombre de la nueva categoría',
                  ),
                ),
                if (widget.categorias.isNotEmpty)
                  TextButton(
                    onPressed: () => setState(() => _nuevaCategoria = false),
                    child: const Text('Usar una categoría existente'),
                  ),
              ],
            ],
            if (_esEdicion) ...[
              const SizedBox(height: 4),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Disponible para la venta'),
                value: _disponible,
                onChanged: (valor) => setState(() => _disponible = valor),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(
                _error!,
                style: const TextStyle(
                  color: XoloyColors.canyonRust,
                  fontSize: 13,
                ),
              ),
            ],
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _guardando ? null : _guardar,
              child: _guardando
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(_esEdicion ? 'Guardar cambios' : 'Crear producto'),
            ),
          ],
        ),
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

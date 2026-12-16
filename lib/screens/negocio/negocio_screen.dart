import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/theme/xoloy_colors.dart';
import 'pedido_chat_screen.dart';

/// Detalle de un negocio: datos básicos + catálogo agrupado por categoría,
/// con acceso a chatear con Xolito para armar un pedido (ver
/// [PedidoChatScreen]). Lee directo de Supabase (RLS pública en
/// empresas/categorias/productos), igual que "Cerca de ti".
class NegocioScreen extends StatefulWidget {
  const NegocioScreen({super.key, required this.empresaId});

  final String empresaId;

  @override
  State<NegocioScreen> createState() => _NegocioScreenState();
}

class _NegocioScreenState extends State<NegocioScreen> {
  Map<String, dynamic>? _empresa;
  List<Map<String, dynamic>> _categorias = [];
  List<Map<String, dynamic>> _productos = [];
  bool _cargando = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    try {
      final cliente = Supabase.instance.client;
      final empresa = await cliente
          .from('empresas')
          .select()
          .eq('id', widget.empresaId)
          .single();
      final categorias = await cliente
          .from('categorias')
          .select()
          .eq('empresa_id', widget.empresaId)
          .order('orden_visual');
      final productos = await cliente
          .from('productos')
          .select()
          .eq('empresa_id', widget.empresaId)
          .eq('disponible', true)
          .order('orden_visual');

      if (!mounted) return;
      setState(() {
        _empresa = empresa;
        _categorias = List<Map<String, dynamic>>.from(categorias);
        _productos = List<Map<String, dynamic>>.from(productos);
        _cargando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'No se pudo cargar el negocio. Revisa tu conexión.';
        _cargando = false;
      });
    }
  }

  List<Map<String, dynamic>> _productosDe(String categoriaId) => _productos
      .where((producto) => producto['categoria_id'] == categoriaId)
      .toList();

  @override
  Widget build(BuildContext context) {
    final nombre = _empresa?['nombre'] as String? ?? 'Negocio';

    return Scaffold(
      backgroundColor: XoloyColors.desertBloom,
      appBar: AppBar(title: Text(nombre)),
      body: _cargando
          ? const Center(
              child: CircularProgressIndicator(color: XoloyColors.canyonRust),
            )
          : _error != null
          ? _EstadoError(
              mensaje: _error!,
              onReintentar: () {
                setState(() => _cargando = true);
                _cargar();
              },
            )
          : _contenido(),
      floatingActionButton: _cargando || _error != null
          ? null
          : FloatingActionButton.extended(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => PedidoChatScreen(
                    empresaId: widget.empresaId,
                    nombreNegocio: nombre,
                  ),
                ),
              ),
              backgroundColor: Theme.of(context).colorScheme.primary,
              foregroundColor: XoloyColors.desertBloom,
              icon: const Icon(Icons.smart_toy_outlined),
              label: const Text('Chatear con Xolito'),
            ),
    );
  }

  Widget _contenido() {
    final descripcion = _empresa?['descripcion'] as String? ?? '';
    final direccion = _empresa?['direccion'] as String? ?? '';
    final horario = _empresa?['horario'] as String? ?? '';

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        if (descripcion.isNotEmpty)
          Text(
            descripcion,
            style: const TextStyle(
              color: XoloyColors.textoOscuro,
              fontSize: 15,
              height: 1.4,
            ),
          ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 16,
          runSpacing: 4,
          children: [
            if (direccion.isNotEmpty)
              _InfoChip(icon: Icons.place_outlined, texto: direccion),
            if (horario.isNotEmpty)
              _InfoChip(icon: Icons.schedule_outlined, texto: horario),
          ],
        ),
        const SizedBox(height: 20),
        if (_categorias.isEmpty && _productos.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Text(
              'Este negocio todavía no tiene catálogo cargado.',
              style: TextStyle(color: XoloyColors.grisXolo),
            ),
          ),
        for (final categoria in _categorias) ...[
          Text(
            categoria['nombre'] as String,
            style: const TextStyle(
              color: XoloyColors.paintedMesa,
              fontWeight: FontWeight.w800,
              fontSize: 17,
            ),
          ),
          const SizedBox(height: 8),
          for (final producto in _productosDe(categoria['id'] as String))
            _FilaProducto(producto: producto),
          const SizedBox(height: 16),
        ],
      ],
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.icon, required this.texto});

  final IconData icon;
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: XoloyColors.grisXolo),
        const SizedBox(width: 4),
        Text(
          texto,
          style: const TextStyle(color: XoloyColors.grisXolo, fontSize: 13),
        ),
      ],
    );
  }
}

class _FilaProducto extends StatelessWidget {
  const _FilaProducto({required this.producto});

  final Map<String, dynamic> producto;

  @override
  Widget build(BuildContext context) {
    final precio = (producto['precio_mxn'] as num).toDouble();
    final descripcion = producto['descripcion'] as String? ?? '';

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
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
                    fontSize: 14.5,
                  ),
                ),
                if (descripcion.isNotEmpty)
                  Text(
                    descripcion,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: XoloyColors.grisXolo,
                      fontSize: 12.5,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Text(
            '\$${precio.toStringAsFixed(2)}',
            style: const TextStyle(
              color: XoloyColors.canyonRust,
              fontWeight: FontWeight.w800,
              fontSize: 14.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _EstadoError extends StatelessWidget {
  const _EstadoError({required this.mensaje, required this.onReintentar});

  final String mensaje;
  final VoidCallback onReintentar;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              mensaje,
              textAlign: TextAlign.center,
              style: const TextStyle(color: XoloyColors.grisXolo),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: onReintentar,
              child: const Text('Reintentar'),
            ),
          ],
        ),
      ),
    );
  }
}

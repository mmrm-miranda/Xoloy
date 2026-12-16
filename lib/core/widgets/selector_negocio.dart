import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../config/env.dart';
import '../providers/empresa_activa_provider.dart';
import '../theme/xoloy_colors.dart';

/// Lista de negocios reales para elegir "mi negocio" mientras no exista
/// registro de negocio contra Supabase (eso es la fase de autenticación,
/// pieza aparte). La usan tanto el POS como el cambio a Modo Tienda: en
/// ambos casos, lo que sigue (vender, Xolito, el resto del panel) necesita
/// saber contra qué negocio real está operando.
class SelectorNegocio extends ConsumerStatefulWidget {
  const SelectorNegocio({super.key, required this.onSeleccionado});

  final ValueChanged<EmpresaActiva> onSeleccionado;

  @override
  ConsumerState<SelectorNegocio> createState() => _SelectorNegocioState();
}

class _SelectorNegocioState extends ConsumerState<SelectorNegocio> {
  List<Map<String, dynamic>> _negocios = [];
  bool _cargando = true;

  /// null = sin error; con texto = por qué no se pudo cargar (se muestra en
  /// vez de "no hay negocios", que antes aparecía igual para una lista
  /// vacía real y para una conexión fallida.
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    if (Env.supabaseUrl.isEmpty || Env.supabasePublishableKey.isEmpty) {
      setState(() {
        _cargando = false;
        _error =
            'Supabase no está configurado en este build (faltan '
            'SUPABASE_URL/SUPABASE_PUBLISHABLE_KEY al compilar).';
      });
      return;
    }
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
      debugPrint('SELECTOR_NEGOCIO_ERROR $e');
      if (!mounted) return;
      setState(() {
        _cargando = false;
        _error = 'No se pudo conectar con Supabase: $e';
      });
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
          else if (_error != null)
            Row(
              children: [
                const Icon(Icons.error_outline, color: XoloyColors.canyonRust),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _error!,
                    style: const TextStyle(color: XoloyColors.canyonRust),
                  ),
                ),
              ],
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
                    onTap: () => widget.onSeleccionado(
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

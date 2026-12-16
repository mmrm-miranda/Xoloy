import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/empresa_activa_provider.dart';
import '../../../core/providers/modo_provider.dart';
import '../../../core/providers/perfil_provider.dart';
import '../../../core/providers/tienda_fija_provider.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/xoloy_colors.dart';

/// Aviso único cuando la tienda fija no se pudo cargar (BD sin responder o
/// sin fila para el slug). Es el mismo texto en el panel y en el SnackBar
/// del botón, para que la recuperación se lea igual en los dos lados.
const String mensajeErrorTiendaFija =
    'No pude cargar la tienda. Intenta de nuevo.';

/// Panel de confirmación del registro en modo tienda.
///
/// Reemplaza al formulario de negocio dentro del panel dividido
/// (`RegisterScreen`): en vez de pedir datos, muestra la tienda fija
/// ("Café Xolo", traída de Supabase) con la que se creará la cuenta y, al
/// pulsar "Entrar a mi tienda", guarda el perfil local y la empresa activa
/// y entra al panel de tienda.
///
/// No lleva Scaffold ni encabezado: el marco lo decide quien lo monta. Los
/// estados son: cargando (spinner), datos (tarjeta + botón) y error (aviso
/// + botón, que vuelve a consultar al pulsarlo).
class PanelTiendaFija extends ConsumerStatefulWidget {
  /// Opcional: se pinta al final del panel, dentro del mismo centrado
  /// (p. ej. el enlace para seguir explorando como visitante).
  final Widget? pie;

  const PanelTiendaFija({super.key, this.pie});

  @override
  ConsumerState<PanelTiendaFija> createState() => _PanelTiendaFijaState();
}

class _PanelTiendaFijaState extends ConsumerState<PanelTiendaFija> {
  TiendaFija? _tienda;
  bool _cargando = true;
  bool _entrando = false;

  @override
  void initState() {
    super.initState();
    _cargarTienda();
  }

  void _mostrarError(String mensaje) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensaje), backgroundColor: XoloyColors.canyonRust),
    );
  }

  /// Carga la tienda fija solo para mostrarla en el panel. Si falla, el
  /// panel queda con el aviso de error y el botón sigue disponible: al
  /// pulsarlo la consulta se repite desde cero.
  Future<void> _cargarTienda() async {
    setState(() {
      _cargando = true;
      _tienda = null;
    });
    try {
      final tienda = await ref.read(tiendaFijaRepositoryProvider).cargar();
      if (!mounted) return;
      setState(() {
        _tienda = tienda;
        _cargando = false;
      });
    } catch (e) {
      // Solo el tipo: el mensaje de la excepción puede traer la URL y
      // credenciales de la petición a Supabase.
      debugPrint('No se pudo cargar la tienda fija (${e.runtimeType}).');
      if (!mounted) return;
      setState(() {
        _tienda = null;
        _cargando = false;
      });
    }
  }

  /// Flujo principal del botón: consulta la tienda de nuevo (dato fresco),
  /// guarda el perfil local y la empresa activa, y entra al panel de tienda
  /// — mismo camino de navegación que el registro de negocio demo.
  Future<void> _entrar() async {
    setState(() => _entrando = true);
    try {
      TiendaFija? tienda;
      try {
        tienda = await ref.read(tiendaFijaRepositoryProvider).cargar();
      } catch (e) {
        debugPrint('No se pudo cargar la tienda fija (${e.runtimeType}).');
        if (mounted) _mostrarError(mensajeErrorTiendaFija);
        return;
      }
      if (tienda == null) {
        if (mounted) _mostrarError(mensajeErrorTiendaFija);
        return;
      }

      try {
        // Mismos campos que usa el registro de negocio: tipo = categoría,
        // WhatsApp vacío (la tienda fija todavía no tiene) y sin reservas.
        await ref.read(perfilNegocioProvider.notifier).guardar(
              nombre: tienda.nombre,
              tipo: tienda.categoria,
              whatsapp: '',
              direccion: tienda.direccion,
              tieneReservas: false,
            );
        // La empresa activa liga el POS a la fila real de `empresas`.
        await ref.read(empresaActivaProvider.notifier).seleccionar(
              EmpresaActiva(id: tienda.id, nombre: tienda.nombre),
            );
      } catch (e) {
        debugPrint('No se pudo preparar la tienda fija (${e.runtimeType}).');
        if (mounted) _mostrarError('No pude preparar tu tienda. Intenta de nuevo.');
        return;
      }

      if (!mounted) return;
      ref.read(modoTiendaProvider.notifier).setTienda();
      Navigator.pushNamedAndRemoveUntil(
        context,
        AppRoutes.homeTienda,
        (route) => route.isFirst,
      );
    } finally {
      if (mounted) setState(() => _entrando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, limits) {
        // Mismo corte y mismos márgenes que RegistroUsuarioContenido, para
        // que la tarjeta del interruptor quede alineada con el panel.
        final esAncho = limits.maxWidth >= 720;

        return SingleChildScrollView(
          padding: EdgeInsets.symmetric(
            horizontal: esAncho ? 40 : 20,
            vertical: 24,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: _TarjetaConfirmacion(
                tienda: _tienda,
                cargando: _cargando,
                entrando: _entrando,
                onEntrar: _entrar,
                pie: widget.pie,
              ),
            ),
          ),
        );
      },
    );
  }
}

// ── Tarjeta de confirmación ───────────────────────────────────────────────────
class _TarjetaConfirmacion extends StatelessWidget {
  final TiendaFija? tienda;
  final bool cargando;
  final bool entrando;
  final VoidCallback onEntrar;
  final Widget? pie;

  const _TarjetaConfirmacion({
    required this.tienda,
    required this.cargando,
    required this.entrando,
    required this.onEntrar,
    this.pie,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
      decoration: BoxDecoration(
        color: XoloyColors.tarjetaClara,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: XoloyColors.desertLichen, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: XoloyColors.adobeRidge.withValues(alpha: 0.12),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (cargando)
            const _CargandoTienda()
          else if (tienda != null) ...[
            _DatosTienda(tienda: tienda!),
            const SizedBox(height: 18),
            const Divider(height: 1, color: XoloyColors.desertLichen),
            const SizedBox(height: 16),
            const Text(
              'Tu cuenta se creará con esta tienda. No necesitas llenar un '
              'formulario: al continuar entrarás directo a su panel.',
              style: TextStyle(
                fontSize: 15,
                color: XoloyColors.adobeRidge,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 20),
            _BotonEntrar(entrando: entrando, onEntrar: onEntrar),
          ] else ...[
            const _AvisoError(),
            const SizedBox(height: 20),
            _BotonEntrar(entrando: entrando, onEntrar: onEntrar),
          ],
          if (pie != null) ...[
            const SizedBox(height: 16),
            pie!,
          ],
        ],
      ),
    );
  }
}

// ── Estado: cargando ──────────────────────────────────────────────────────────
class _CargandoTienda extends StatelessWidget {
  const _CargandoTienda();

  @override
  Widget build(BuildContext context) {
    // `Semantics` no es const en esta versión de Flutter: el resto sí.
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Center(
        child: Semantics(
          label: 'Cargando la tienda',
          child: const SizedBox(
            width: 28,
            height: 28,
            child: CircularProgressIndicator(
              strokeWidth: 3,
              color: XoloyColors.canyonRust,
            ),
          ),
        ),
      ),
    );
  }
}

// ── Estado: datos de la tienda ────────────────────────────────────────────────
class _DatosTienda extends StatelessWidget {
  final TiendaFija tienda;

  const _DatosTienda({required this.tienda});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Mancha circular con el ícono de tienda. Decorativa para el lector
        // de pantalla: el nombre ya se anuncia como encabezado.
        ExcludeSemantics(
          child: Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: XoloyColors.desertOasis.withValues(alpha: 0.45),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.storefront_outlined,
              size: 34,
              color: XoloyColors.paintedMesa,
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(
                  tienda.nombre,
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: XoloyColors.textoOscuro,
                    height: 1.15,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: XoloyColors.sunbakedClay.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: XoloyColors.desertLichen),
                ),
                child: Text(
                  tienda.categoria,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: XoloyColors.textoOscuro,
                  ),
                ),
              ),
              if (tienda.direccion.isNotEmpty) ...[
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 2),
                      child: Icon(
                        Icons.place_outlined,
                        size: 16,
                        color: XoloyColors.adobeRidge,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        tienda.direccion,
                        style: const TextStyle(
                          fontSize: 14,
                          color: XoloyColors.adobeRidge,
                          height: 1.3,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

// ── Estado: error ─────────────────────────────────────────────────────────────
class _AvisoError extends StatelessWidget {
  const _AvisoError();

  @override
  Widget build(BuildContext context) {
    // `liveRegion` anuncia el aviso apenas aparece, sin esperar a que el
    // usuario navegue por la tarjeta con el lector de pantalla.
    return Semantics(
      liveRegion: true,
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.only(top: 1),
            child: Icon(
              Icons.error_outline,
              size: 20,
              color: XoloyColors.canyonRust,
            ),
          ),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              mensajeErrorTiendaFija,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: XoloyColors.canyonRust,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Botón principal ───────────────────────────────────────────────────────────
class _BotonEntrar extends StatelessWidget {
  final bool entrando;
  final VoidCallback onEntrar;

  const _BotonEntrar({required this.entrando, required this.onEntrar});

  @override
  Widget build(BuildContext context) {
    // Mismo estilo que el "Entrar a mi tienda" del registro de negocio:
    // ElevatedButton del tema con spinner dentro mientras carga.
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: entrando ? null : onEntrar,
        child: entrando
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: XoloyColors.desertBloom,
                ),
              )
            : const Text(
                'Entrar a mi tienda',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
      ),
    );
  }
}

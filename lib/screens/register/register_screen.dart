import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/accesibilidad_provider.dart';
import '../../core/theme/xoloy_colors.dart';
import '../register_usuario/widgets/registro_usuario_contenido.dart';
import 'widgets/panel_ilustracion.dart';
import 'widgets/panel_tienda_fija.dart';
import 'widgets/register_header.dart';
import 'widgets/textos_registro.dart';

/// Registro en panel dividido: a la izquierda la ilustración del modo elegido
/// (alebrije de usuario o kawaii de tienda) y, sobre el fondo de color, el
/// contenido a la derecha.
///
/// El interruptor "Registrarme como tienda" cambia DOS cosas a la vez en la
/// misma pantalla, sin navegar: la ilustración del panel y el contenido
/// derecho — el formulario de usuario, o el panel de confirmación de la
/// tienda fija ([PanelTiendaFija]), que registra directo con "Café Xolo"
/// sin pedir datos.
class RegisterScreen extends ConsumerStatefulWidget {
  /// true = abre ya en modo tienda (switch encendido, con el panel de la
  /// tienda fija); false (por defecto) = abre en modo usuario, como siempre.
  ///
  /// Quien decide el valor inicial es quien navega: PerfilScreen lo pasa con
  /// el modo que el usuario trae puesto; desde Login no se pasa nada.
  final bool esTienda;

  const RegisterScreen({super.key, this.esTienda = false});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  /// true = modo tienda: ilustración kawaii y panel de la tienda fija.
  ///
  /// Arranca con el modo que pidió quien navegó ([RegisterScreen.esTienda]).
  bool _esTienda = false;

  @override
  void initState() {
    super.initState();
    _esTienda = widget.esTienda;
  }

  /// Llave del formulario de usuario. Con ella se le pregunta al formulario
  /// montado si quedó algo escrito, justo antes de descartarlo al cambiar
  /// de modo. El lado de tienda ya no monta formulario: el panel de la
  /// tienda fija no recibe datos que se puedan perder.
  final _claveUsuario = GlobalKey<RegistroUsuarioContenidoState>();

  /// Cambia de modo (usuario ↔ tienda). Si el formulario de usuario que se
  /// va a descartar tiene datos escritos, pide confirmación antes de
  /// borrarlo; si está vacío (o el cambio viene desde el panel de tienda),
  /// cambia directo.
  Future<void> _cambiarModo(bool esTienda) async {
    // Solo el formulario de usuario puede tener datos que se perderían. Si
    // está desmontado (cambio de vuelta desde la tienda fija), no hay nada
    // que confirmar.
    final hayDatos = _claveUsuario.currentState?.hayDatosEscritos ?? false;

    if (hayDatos) {
      final confirmado = await _confirmarCambioDeModo();
      if (!confirmado) return;
    }
    if (!mounted) return;
    setState(() => _esTienda = esTienda);
  }

  /// Diálogo de confirmación antes de descartar lo escrito. Devuelve true
  /// solo si el usuario elige "Continuar"; cerrar con la barrera o con
  /// "Cancelar" devuelve false y no cambia nada.
  Future<bool> _confirmarCambioDeModo() async {
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: XoloyColors.tarjetaClara,
        title: const Text('¿Cambiar de modo?'),
        content: const Text('Cambiar de modo borrará lo que escribiste.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(
              foregroundColor: XoloyColors.canyonRust,
              textStyle: const TextStyle(fontWeight: FontWeight.w700),
            ),
            child: const Text('Continuar'),
          ),
        ],
      ),
    );
    return confirmado ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final escala = getTextScale(ref.watch(letraGrandeProvider));

    return MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: TextScaler.linear(escala)),
      child: Scaffold(
        backgroundColor: XoloyColors.desertBloom,
        body: Column(
          children: [
            RegisterHeader(
              titulo: _esTienda ? tituloRegistroNegocio : tituloRegistroUsuario,
              subtitulo: _esTienda
                  ? subtituloRegistroNegocio
                  : subtituloRegistroUsuario,
              onBack: () => Navigator.maybePop(context),
            ),
            Expanded(
              child: SafeArea(
                top: false,
                child: LayoutBuilder(
                  builder: (context, limits) {
                    // Corte de 720 ya usado en el proyecto con LayoutBuilder.
                    final esAncho = limits.maxWidth >= 720;

                    final panel = PanelIlustracion(
                      asset: _esTienda
                          ? 'assets/almacen_t.png'
                          : 'assets/principal_u.png',
                      titulo: _esTienda ? 'Negocio' : 'Usuario',
                      descripcion: _esTienda
                          ? 'Recibe cotizaciones por WhatsApp, cobra en el '
                              'mostrador y ten tus ventas a la mano.'
                          : 'Pide, cotiza y paga en los comercios de tu zona. '
                              'Tus intereses y tus compras quedan guardados '
                              'en este dispositivo.',
                      iconoRespaldo: _esTienda
                          ? Icons.storefront_outlined
                          : Icons.person_outline_rounded,
                      compacto: !esAncho,
                    );

                    final formulario = _Formulario(
                      esTienda: _esTienda,
                      onCambioModo: _cambiarModo,
                      claveUsuario: _claveUsuario,
                    );

                    if (esAncho) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(flex: 4, child: panel),
                          Expanded(flex: 6, child: formulario),
                        ],
                      );
                    }

                    // Angosto: la ilustración se apila arriba y el formulario
                    // ocupa el resto (con su propio scroll). El formulario va
                    // con Expanded porque adentro tiene su propio Column con
                    // Expanded: sin altura acotada directa, RenderFlex no
                    // puede repartir y truena.
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        panel,
                        Expanded(child: formulario),
                      ],
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Lado derecho: interruptor + contenido activo ──────────────────────────────
class _Formulario extends StatelessWidget {
  final bool esTienda;
  final ValueChanged<bool> onCambioModo;
  final GlobalKey<RegistroUsuarioContenidoState> claveUsuario;

  const _Formulario({
    required this.esTienda,
    required this.onCambioModo,
    required this.claveUsuario,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, limits) {
        // Mismo corte y mismo margen que usa RegistroUsuarioContenido, para
        // que la tarjeta del interruptor quede alineada con los campos.
        final esAncho = limits.maxWidth >= 720;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(esAncho ? 40 : 20, 16,
                  esAncho ? 40 : 20, 4),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: _TarjetaModo(
                    esTienda: esTienda,
                    onCambio: onCambioModo,
                  ),
                ),
              ),
            ),
            Expanded(
              child: esTienda
                  // Con el switch encendido ya no se pide el formulario de
                  // negocio: se muestra el panel que registra directo con la
                  // tienda fija de la base de datos.
                  ? PanelTiendaFija(pie: const _SeguirComoVisitante())
                  : RegistroUsuarioContenido(
                      key: claveUsuario,
                      pie: const _SeguirComoVisitante(),
                    ),
            ),
          ],
        );
      },
    );
  }
}

// ── Interruptor de modo ───────────────────────────────────────────────────────
/// Tarjeta con el interruptor "Registrarme como tienda". Usa el control
/// estándar de Material (`Switch`) envuelto en `Semantics`, para que el lector
/// de pantalla anuncie la etiqueta Y el estado en un solo anuncio.
class _TarjetaModo extends StatelessWidget {
  final bool esTienda;
  final ValueChanged<bool> onCambio;

  const _TarjetaModo({
    required this.esTienda,
    required this.onCambio,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(left: 18, right: 4, top: 2, bottom: 2),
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
      child: Row(
        children: [
          // La etiqueta se anuncia UNA sola vez, desde el `Semantics` del
          // switch (que la entrega junto con el estado). Sin
          // `ExcludeSemantics` el lector de pantalla la leería dos veces:
          // una por el texto suelto y otra por el interruptor.
          const Expanded(
            child: ExcludeSemantics(
              child: Text(
                'Registrarme como tienda',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: XoloyColors.textoOscuro,
                  height: 1.25,
                ),
              ),
            ),
          ),
          Semantics(
            label: 'Registrarme como tienda',
            child: Switch(
              value: esTienda,
              onChanged: onCambio,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Seguir sin registro ───────────────────────────────────────────────────────
class _SeguirComoVisitante extends StatelessWidget {
  const _SeguirComoVisitante();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: () =>
                Navigator.popUntil(context, (route) => route.isFirst),
            style: OutlinedButton.styleFrom(
              foregroundColor: XoloyColors.paintedMesa,
              side: const BorderSide(color: XoloyColors.paintedMesa, width: 1.5),
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              textStyle: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            child: const Text('Seguir explorando como visitante'),
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'No necesitas registrarte para mirar los comercios.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 15,
            color: XoloyColors.adobeRidge,
            height: 1.35,
          ),
        ),
      ],
    );
  }
}

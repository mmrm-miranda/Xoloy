import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/accesibilidad_provider.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/xoloy_colors.dart';
import 'widgets/register_header.dart';

/// Selector inicial del registro: elegir entre entrar como Usuario o
/// registrar un Negocio, o seguir explorando como visitante.
class RegisterScreen extends ConsumerWidget {
  const RegisterScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final escala = getTextScale(ref.watch(letraGrandeProvider));

    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(escala)),
      child: Scaffold(
        backgroundColor: XoloyColors.desertBloom,
        body: Column(
          children: [
            RegisterHeader(
              titulo: '¿Cómo quieres usar Xoloy?',
              subtitulo: 'Elige lo que más te sirva. Después puedes cambiar.',
              onBack: () => Navigator.maybePop(context),
            ),
            Expanded(
              child: SafeArea(
                top: false,
                child: LayoutBuilder(
                  builder: (context, limits) {
                    final esAncho = limits.maxWidth >= 720;
                    final contenido = Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (esAncho)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: const [
                              Expanded(child: _OpcionUsuario()),
                              SizedBox(width: 16),
                              Expanded(child: _OpcionNegocio()),
                            ],
                          )
                        else ...[
                          const _OpcionUsuario(),
                          const SizedBox(height: 16),
                          const _OpcionNegocio(),
                        ],
                        const SizedBox(height: 24),
                        const _SeguirComoVisitante(),
                      ],
                    );

                    return SingleChildScrollView(
                      padding: EdgeInsets.symmetric(
                        horizontal: esAncho ? 40 : 20,
                        vertical: 24,
                      ),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 880),
                          child: contenido,
                        ),
                      ),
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

// ── Opción: Usuario ────────────────────────────────────────────────────────────
class _OpcionUsuario extends StatelessWidget {
  const _OpcionUsuario();

  @override
  Widget build(BuildContext context) {
    return _TarjetaOpcion(
      icono: Icons.person_outline_rounded,
      titulo: 'Usuario',
      desc: 'Pide, cotiza y paga en los comercios de tu zona. '
          'Tus intereses y tus compras quedan guardados en este dispositivo.',
      etiqueta: 'Empezar como usuario',
      onTap: () => Navigator.pushNamed(context, AppRoutes.registroUsuario),
    );
  }
}

// ── Opción: Negocio ────────────────────────────────────────────────────────────
class _OpcionNegocio extends StatelessWidget {
  const _OpcionNegocio();

  @override
  Widget build(BuildContext context) {
    return _TarjetaOpcion(
      icono: Icons.storefront_outlined,
      titulo: 'Negocio',
      desc: 'Recibe cotizaciones por WhatsApp, cobra en el mostrador '
          'y ten tus ventas a la mano.',
      etiqueta: 'Registrar mi negocio',
      onTap: () => Navigator.pushNamed(context, AppRoutes.registroNegocio),
    );
  }
}

class _TarjetaOpcion extends StatefulWidget {
  final IconData icono;
  final String titulo;
  final String desc;
  final String etiqueta;
  final VoidCallback onTap;

  const _TarjetaOpcion({
    required this.icono,
    required this.titulo,
    required this.desc,
    required this.etiqueta,
    required this.onTap,
  });

  @override
  State<_TarjetaOpcion> createState() => _TarjetaOpcionState();
}

class _TarjetaOpcionState extends State<_TarjetaOpcion> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: _hovered ? XoloyColors.sunbakedClay : XoloyColors.tarjetaClara,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: _hovered ? XoloyColors.canyonRust : XoloyColors.desertLichen,
                width: 2,
              ),
              boxShadow: [
                BoxShadow(
                  color: XoloyColors.adobeRidge
                      .withValues(alpha: _hovered ? 0.28 : 0.12),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: const BoxDecoration(
                    color: XoloyColors.desertOasis,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(widget.icono, size: 34, color: XoloyColors.paintedMesa),
                ),
                const SizedBox(height: 16),
                Text(
                  widget.titulo,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: XoloyColors.textoOscuro,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  widget.desc,
                  style: const TextStyle(
                    fontSize: 16,
                    color: XoloyColors.adobeRidge,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      widget.etiqueta,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: XoloyColors.canyonRust,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(
                      Icons.arrow_forward_rounded,
                      color: XoloyColors.canyonRust,
                      size: 22,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Seguir sin registro ────────────────────────────────────────────────────────
class _SeguirComoVisitante extends StatelessWidget {
  const _SeguirComoVisitante();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: () => Navigator.popUntil(context, (route) => route.isFirst),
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

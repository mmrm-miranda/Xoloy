import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/accesibilidad_provider.dart';
import '../../core/providers/modo_provider.dart';
import '../../core/providers/perfil_provider.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/xoloy_colors.dart';
import '../../core/widgets/xoloy_perfil_card.dart';
import '../register/widgets/panel_ilustracion.dart';

/// Mi perfil: la tarjeta con giro 3D de la cuenta activa.
///
/// El modo decide la fuente: en Modo Tienda se lee el negocio registrado, en
/// Modo Usuario la persona. Si no hay nada guardado en este dispositivo se
/// ofrece el registro en vez de dejar la pantalla vacía. Ningún dato se pide
/// al backend: todo vive en las preferencias locales.
///
/// Mismo panel dividido que Registro y Login: a la izquierda la ilustración
/// del modo, a la derecha el contenido de perfil. El corte de 720 px decide
/// si van en fila o apilados.
class PerfilScreen extends ConsumerWidget {
  const PerfilScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final letraGrande = ref.watch(letraGrandeProvider);
    final esTienda = ref.watch(modoTiendaProvider);
    final usuario = ref.watch(perfilUsuarioProvider);
    final negocio = ref.watch(perfilNegocioProvider);

    return Scaffold(
      backgroundColor: XoloyColors.desertBloom,
      appBar: AppBar(title: const Text('Mi perfil')),
      // Misma escala que las homes: el control "Aa" del header aplica en toda
      // la app, aunque esta pantalla viva en otra ruta.
      body: MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(getTextScale(letraGrande))),
        child: SafeArea(
          top: false,
          child: LayoutBuilder(
            builder: (context, limits) {
              // Mismo corte de 720 que RegisterScreen y LoginScreen.
              final esAncho = limits.maxWidth >= 720;

              final panel = PanelIlustracion(
                asset: esTienda
                    ? 'assets/almacen_t.png'
                    : 'assets/principal_u.png',
                titulo: esTienda ? 'Tu tienda en Xoloy' : 'Tu cuenta en Xoloy',
                descripcion: esTienda
                    ? 'Consulta tu negocio y decide si quieres recibir '
                        'reservas y adelantos.'
                    : 'Revisa tu folio, tus datos y tus preferencias en un '
                        'solo lugar.',
                iconoRespaldo: esTienda
                    ? Icons.storefront_outlined
                    : Icons.person_outline_rounded,
                compacto: !esAncho,
              );

              final contenido = _ContenidoPerfil(
                esTienda: esTienda,
                usuario: usuario,
                negocio: negocio,
                ref: ref,
              );

              if (esAncho) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(flex: 4, child: panel),
                    Expanded(flex: 6, child: contenido),
                  ],
                );
              }

              // Angosto: la ilustración se apila arriba en modo compacto y el
              // contenido ocupa el resto con su propio scroll (mismo armazón
              // que LoginScreen angosto).
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  panel,
                  Expanded(child: contenido),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Lado derecho del panel dividido: el contenido de perfil con su propio
/// scroll y el mismo ancho máximo de 520 que ya usaba la pantalla suelta.
class _ContenidoPerfil extends StatelessWidget {
  final bool esTienda;
  final PerfilUsuario? usuario;
  final PerfilNegocio? negocio;
  final WidgetRef ref;

  const _ContenidoPerfil({
    required this.esTienda,
    required this.usuario,
    required this.negocio,
    required this.ref,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: esTienda
              ? _CuerpoNegocio(negocio: negocio, ref: ref)
              : _CuerpoUsuario(usuario: usuario),
        ),
      ),
    );
  }
}

class _CuerpoUsuario extends StatelessWidget {
  final PerfilUsuario? usuario;

  const _CuerpoUsuario({required this.usuario});

  @override
  Widget build(BuildContext context) {
    final perfil = usuario;
    if (perfil == null) {
      return const _EstadoVacio(esTienda: false);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        XoloyPerfilCard(
          nombre: perfil.nombre,
          subtitulo: perfil.telefono.isEmpty ? 'Cuenta local' : perfil.telefono,
          folio: perfil.id,
          etiquetaModo: 'Usuario',
          categoria: perfil.intereses.isEmpty
              ? null
              : perfil.intereses.take(3).join(' · '),
          referencia: perfil.id,
          detalleReverso:
              'Con este folio quedan tus reseñas, pedidos y adelantos en este dispositivo.',
          avatarAsset: 'assets/perfil_usuario.jpeg',
        ),
      ],
    );
  }
}

class _CuerpoNegocio extends StatefulWidget {
  final PerfilNegocio? negocio;
  final WidgetRef ref;

  const _CuerpoNegocio({required this.negocio, required this.ref});

  @override
  State<_CuerpoNegocio> createState() => _CuerpoNegocioState();
}

class _CuerpoNegocioState extends State<_CuerpoNegocio> {
  bool _guardando = false;

  Future<void> _cambiarTieneReservas(PerfilNegocio perfil, bool valor) async {
    setState(() => _guardando = true);
    try {
      await widget.ref
          .read(perfilNegocioProvider.notifier)
          .guardar(
            nombre: perfil.nombre,
            tipo: perfil.tipo,
            whatsapp: perfil.whatsapp,
            direccion: perfil.direccion,
            tieneReservas: valor,
          );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('No pude guardar el cambio: $e'),
            backgroundColor: XoloyColors.canyonRust,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final perfil = widget.negocio;
    if (perfil == null) {
      return const _EstadoVacio(esTienda: true);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        XoloyPerfilCard(
          esTienda: true,
          nombre: perfil.nombre,
          subtitulo: perfil.tipo.isEmpty ? 'Negocio local' : perfil.tipo,
          folio: perfil.id,
          etiquetaModo: 'Tienda (POS)',
          categoria: perfil.tieneReservas
              ? 'Con reservas y adelantos'
              : 'Cobro directo, sin reservas',
          referencia: perfil.id,
          detalleReverso: perfil.direccion.isEmpty
              ? 'Negocio local de este dispositivo.'
              : perfil.direccion,
          avatarAsset: 'assets/perfil_vendedor.jpeg',
        ),
        const SizedBox(height: 16),
        _ToggleReservas(
          activo: perfil.tieneReservas,
          guardando: _guardando,
          onCambiar: (valor) => _cambiarTieneReservas(perfil, valor),
        ),
      ],
    );
  }
}

/// Switch para corregir después la respuesta de registro: decide si Agenda
/// y Adelantos aparecen en Modo Tienda (ver `_SeccionTienda.esDeReservas`
/// en home_tienda_screen.dart).
class _ToggleReservas extends StatelessWidget {
  final bool activo;
  final bool guardando;
  final ValueChanged<bool> onCambiar;

  const _ToggleReservas({
    required this.activo,
    required this.guardando,
    required this.onCambiar,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: XoloyColors.tarjetaClara,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: XoloyColors.adobeRidge, width: 1.5),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Reservas y adelantos',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: XoloyColors.textoOscuro,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  activo
                      ? 'Agenda y Adelantos aparecen en tu tienda.'
                      : 'Agenda y Adelantos están ocultos en tu tienda.',
                  style: const TextStyle(
                    fontSize: 14,
                    color: XoloyColors.adobeRidge,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          guardando
              ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2.5),
                )
              : Switch(
                  value: activo,
                  activeThumbColor: XoloyColors.canyonRust,
                  onChanged: onCambiar,
                ),
        ],
      ),
    );
  }
}

/// Estado sin cuenta: invita a registrarse en vez de mostrar un hueco.
class _EstadoVacio extends StatelessWidget {
  final bool esTienda;

  const _EstadoVacio({required this.esTienda});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 26, 22, 22),
      decoration: BoxDecoration(
        color: XoloyColors.tarjetaClara,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: XoloyColors.adobeRidge, width: 2),
        boxShadow: [
          BoxShadow(
            color: XoloyColors.adobeRidge.withValues(alpha: 0.3),
            offset: const Offset(0, 5),
            blurRadius: 0,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Icon(
            esTienda ? Icons.storefront_outlined : Icons.person_outline,
            size: 44,
            color: XoloyColors.paintedMesa,
          ),
          const SizedBox(height: 14),
          Text(
            esTienda
                ? 'Este dispositivo aún no tiene un negocio'
                : 'Este dispositivo aún no tiene una cuenta',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: XoloyColors.paintedMesa,
              fontSize: 18,
              fontWeight: FontWeight.w800,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            esTienda
                ? 'Registra tu negocio para cobrar con CoDi y llevar tus cuentas desde aquí.'
                : 'Regístrate para que tus reseñas, pedidos y adelantos queden con tu folio.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: XoloyColors.textoOscuro,
              fontSize: 14,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            // Siempre al panel dividido (`/registro`): el modo inicial del
            // interruptor lo decide la ruta con `arguments`, así el visitante
            // llega con "Registrarme como tienda" apagado y la tienda con él
            // encendido.
            onPressed: () => Navigator.pushNamed(
              context,
              AppRoutes.registro,
              arguments: esTienda,
            ),
            style: ElevatedButton.styleFrom(
              // El tema usa Size.fromHeight(52), que en un ancho acotado
              // fuerza ancho infinito; aquí se fija explícito.
              minimumSize: const Size(64, 52),
            ),
            child: Text(esTienda ? 'Registrar mi negocio' : 'Crear mi cuenta'),
          ),
          const SizedBox(height: 16),
          const _PieBeneficio(compacto: true),
        ],
      ),
    );
  }
}

/// Cierre honesto: el beneficio real del producto, sin adornos.
class _PieBeneficio extends StatelessWidget {
  final bool compacto;

  const _PieBeneficio({this.compacto = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: compacto ? XoloyColors.desertLichen : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: XoloyColors.adobeRidge.withValues(alpha: 0.45),
          width: 1.5,
        ),
      ),
      child: const Row(
        children: [
          Icon(
            Icons.check_circle_outline_rounded,
            size: 20,
            color: XoloyColors.sagebrush,
          ),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Cobros CoDi sin comisión con Pey',
              style: TextStyle(
                color: XoloyColors.paintedMesa,
                fontSize: 14,
                fontWeight: FontWeight.w600,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

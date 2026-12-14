import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/accesibilidad_provider.dart';
import '../../core/providers/modo_provider.dart';
import '../../core/providers/perfil_provider.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/xoloy_colors.dart';
import '../../core/widgets/xoloy_perfil_card.dart';

/// Mi perfil: la tarjeta con giro 3D de la cuenta activa.
///
/// El modo decide la fuente: en Modo Tienda se lee el negocio registrado, en
/// Modo Usuario la persona. Si no hay nada guardado en este dispositivo se
/// ofrece el registro en vez de dejar la pantalla vacía. Ningún dato se pide
/// al backend: todo vive en las preferencias locales.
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
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(getTextScale(letraGrande)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: esTienda
                    ? _CuerpoNegocio(negocio: negocio)
                    : _CuerpoUsuario(usuario: usuario),
              ),
            ),
          ),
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

class _CuerpoNegocio extends StatelessWidget {
  final PerfilNegocio? negocio;

  const _CuerpoNegocio({required this.negocio});

  @override
  Widget build(BuildContext context) {
    final perfil = negocio;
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
      ],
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
            onPressed: () => Navigator.pushNamed(
              context,
              esTienda ? AppRoutes.registroNegocio : AppRoutes.registroUsuario,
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

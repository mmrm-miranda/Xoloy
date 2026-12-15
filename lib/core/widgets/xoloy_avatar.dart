import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/auth_provider.dart';
import '../providers/modo_provider.dart';
import '../theme/xoloy_colors.dart';

/// Avatar circular de "Mi perfil", compartido por [XoloyHeader] y
/// [XoloySidebar]: foto real si hay sesión iniciada ([authProvider]),
/// círculo vacío (solo contorno) si todavía no te registras.
///
/// La foto respeta el modo ([modoTiendaProvider]): vendedor en Modo Tienda,
/// usuario en Modo Usuario.
class XoloyAvatar extends ConsumerWidget {
  final VoidCallback onTap;
  final double tamano;

  const XoloyAvatar({super.key, required this.onTap, this.tamano = 48});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final registrado = ref.watch(authProvider);
    final esTienda = ref.watch(modoTiendaProvider);

    return Tooltip(
      message: registrado ? 'Mi perfil' : 'Regístrate o inicia sesión',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(tamano / 2),
          child: Container(
            width: tamano,
            height: tamano,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: registrado
                    ? XoloyColors.sunbakedClay
                    : XoloyColors.desertBloom.withValues(alpha: 0.55),
                width: registrado ? 2 : 1.5,
              ),
            ),
            child: registrado
                ? ClipOval(
                    child: Image.asset(
                      esTienda
                          ? 'assets/perfil_vendedor.jpeg'
                          : 'assets/perfil_usuario.jpeg',
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Icon(
                        Icons.person_outline,
                        color: XoloyColors.desertBloom,
                        size: tamano * 0.62,
                      ),
                    ),
                  )
                : Icon(
                    Icons.person_outline,
                    color: XoloyColors.desertBloom.withValues(alpha: 0.55),
                    size: tamano * 0.58,
                  ),
          ),
        ),
      ),
    );
  }
}

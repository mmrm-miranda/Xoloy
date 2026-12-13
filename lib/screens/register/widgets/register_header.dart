import 'package:flutter/material.dart';
import '../../../core/theme/xoloy_colors.dart';

/// Encabezado del flujo de registro (selector y perfil de usuario).
/// Barra Painted Mesa con marca, título y —si se pasa— botón de atrás.
class RegisterHeader extends StatelessWidget {
  final String titulo;
  final String subtitulo;
  final VoidCallback? onBack;

  const RegisterHeader({
    super.key,
    required this.titulo,
    required this.subtitulo,
    this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: XoloyColors.paintedMesa,
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 20,
        bottom: 26,
        left: 20,
        right: 20,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (onBack != null) ...[
                IconButton(
                  onPressed: onBack,
                  tooltip: 'Atrás',
                  icon: const Icon(
                    Icons.arrow_back_ios_new,
                    color: XoloyColors.desertBloom,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 4),
              ],
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: XoloyColors.tarjetaClara,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.asset(
                    'assets/icono_xolo.png',
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const Icon(
                      Icons.storefront_rounded,
                      color: XoloyColors.paintedMesa,
                      size: 22,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              const Text(
                'XOLOY',
                style: TextStyle(
                  color: XoloyColors.desertOasis,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            titulo,
            style: const TextStyle(
              color: XoloyColors.desertBloom,
              fontSize: 26,
              fontWeight: FontWeight.w800,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitulo,
            style: const TextStyle(
              color: XoloyColors.desertOasis,
              fontSize: 15,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import '../../../core/theme/xoloy_colors.dart';

class LoginHeader extends StatelessWidget {
  const LoginHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: XoloyColors.paintedMesa,
      padding: const EdgeInsets.only(top: 60, bottom: 32),
      child: Column(
        children: [
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              color: XoloyColors.tarjetaClara,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: XoloyColors.adobeRidge.withValues(alpha: 0.2),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.asset(
                'assets/icono_xolo.png',
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(
                  color: XoloyColors.tarjetaClara,
                  child: const Center(
                    child: Text(
                      'X',
                      style: TextStyle(
                        fontSize: 36,
                        fontWeight: FontWeight.bold,
                        color: XoloyColors.paintedMesa,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Bienvenido de vuelta',
            style: TextStyle(
              color: XoloyColors.desertBloom,
              fontSize: 26,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Inicia sesión en tu cuenta',
            style: TextStyle(
              color: XoloyColors.desertOasis,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}

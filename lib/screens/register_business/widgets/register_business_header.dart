import 'package:flutter/material.dart';
import '../../../core/theme/xoloy_colors.dart';
import '../../register/widgets/textos_registro.dart';

class RegisterBusinessHeader extends StatelessWidget {
  const RegisterBusinessHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: XoloyColors.paintedMesa,
      padding: const EdgeInsets.only(top: 52, bottom: 24, left: 20, right: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: const Icon(Icons.arrow_back_ios_new, color: XoloyColors.desertBloom, size: 20),
              ),
              const SizedBox(width: 16),
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: XoloyColors.tarjetaClara,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: [
                    BoxShadow(
                      color: XoloyColors.adobeRidge.withValues(alpha: 0.2),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.asset(
                    'assets/icono_xolo.png',
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const SizedBox(),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              const Text(
                'XOLOY',
                style: TextStyle(color: XoloyColors.desertOasis, fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Text(
            tituloRegistroNegocio,
            style: TextStyle(
              color: XoloyColors.desertBloom,
              fontSize: 26,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            subtituloRegistroNegocio,
            style: TextStyle(color: XoloyColors.desertOasis, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

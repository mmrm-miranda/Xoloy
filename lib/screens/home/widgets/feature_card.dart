import 'package:flutter/material.dart';
import '../../../core/theme/xoloy_colors.dart';
import '../models/feature_item.dart';

class FeatureCard extends StatelessWidget {
  final FeatureItem item;
  final VoidCallback onTap;

  const FeatureCard({super.key, required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: XoloyColors.tarjetaClara,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: XoloyColors.desertLichen, width: 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (item.icon != null) ...[
                  Icon(item.icon, size: 20, color: XoloyColors.canyonRust),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Text(
                    item.title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: XoloyColors.textoOscuro,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              item.description,
              style: const TextStyle(fontSize: 12, color: XoloyColors.grisXolo),
            ),
          ],
        ),
      ),
    );
  }
}

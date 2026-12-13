import 'package:flutter/material.dart';
import '../../core/theme/xoloy_colors.dart';

class PagosScreen extends StatelessWidget {
  const PagosScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: XoloyColors.desertBloom,
      appBar: AppBar(
        title: const Text('Cobrar / CoDi Pey'),
        backgroundColor: XoloyColors.paintedMesa,
        foregroundColor: XoloyColors.desertBloom,
        elevation: 0,
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.qr_code_2_rounded, size: 100, color: XoloyColors.paintedMesa),
            const SizedBox(height: 20),
            const Text(
              'Generación de QR CoDi',
              style: TextStyle(color: XoloyColors.paintedMesa, fontSize: 22, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            const Text(
              'Integración con Pey — próximamente',
              style: TextStyle(color: XoloyColors.adobeRidge, fontSize: 15),
            ),
            const SizedBox(height: 32),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 40),
              child: ElevatedButton(
                onPressed: () {},
                style: ElevatedButton.styleFrom(
                  backgroundColor: XoloyColors.canyonRust,
                  foregroundColor: XoloyColors.desertBloom,
                  minimumSize: const Size(double.infinity, 52),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  elevation: 0,
                ),
                child: const Text('Generar QR de cobro', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

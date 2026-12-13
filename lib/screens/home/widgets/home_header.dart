import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/theme/xoloy_colors.dart';
import '../../login/login_screen.dart';

class HomeHeader extends StatelessWidget {
  final String location;

  const HomeHeader({super.key, required this.location});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: XoloyColors.paintedMesa,
      padding: const EdgeInsets.only(top: 52, bottom: 36, left: 20, right: 20),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Consumer(
                builder: (context, ref, child) {
                  final isLoggedIn = ref.watch(authProvider);
                  return GestureDetector(
                    onTap: () {
                      if (!isLoggedIn) {
                        Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
                      } else {
                        showDialog(
                          context: context,
                          builder: (ctx) => Dialog(
                            backgroundColor: XoloyColors.desertBloom,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                            child: Padding(
                              padding: const EdgeInsets.all(24.0),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color: XoloyColors.sunbakedClay.withValues(alpha: 0.3),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(Icons.logout_rounded, color: XoloyColors.canyonRust, size: 36),
                                  ),
                                  const SizedBox(height: 20),
                                  const Text(
                                    'Cerrar sesión',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: XoloyColors.textoOscuro),
                                  ),
                                  const SizedBox(height: 8),
                                  const Text(
                                    '¿Estás seguro que deseas salir de tu cuenta?',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(fontSize: 14, color: XoloyColors.grisXolo),
                                  ),
                                  const SizedBox(height: 28),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: OutlinedButton(
                                          onPressed: () => Navigator.pop(ctx),
                                          style: OutlinedButton.styleFrom(
                                            foregroundColor: XoloyColors.paintedMesa,
                                            side: const BorderSide(color: XoloyColors.desertLichen),
                                            padding: const EdgeInsets.symmetric(vertical: 14),
                                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                          ),
                                          child: const Text('Cancelar', style: TextStyle(fontWeight: FontWeight.w600)),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: ElevatedButton(
                                          onPressed: () {
                                            Navigator.pop(ctx);
                                            ref.read(authProvider.notifier).logout();
                                          },
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: XoloyColors.canyonRust,
                                            foregroundColor: XoloyColors.desertBloom,
                                            padding: const EdgeInsets.symmetric(vertical: 14),
                                            elevation: 0,
                                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                          ),
                                          child: const Text('Salir', style: TextStyle(fontWeight: FontWeight.w600)),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }
                    },
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: isLoggedIn ? XoloyColors.tarjetaClara : Colors.transparent,
                        shape: BoxShape.circle,
                        border: isLoggedIn ? null : Border.all(color: XoloyColors.desertBloom, width: 1.5),
                      ),
                      child: isLoggedIn
                          ? ClipOval(child: Image.asset('assets/icono_xolo.png', fit: BoxFit.cover, errorBuilder: (_, _, _) => const Icon(Icons.person_outline, color: XoloyColors.paintedMesa)))
                          : const Icon(Icons.person_outline, color: XoloyColors.desertBloom),
                    ),
                  );
                },
              ),
              Text(
                location,
                style: const TextStyle(color: XoloyColors.desertOasis, fontSize: 13),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              color: XoloyColors.tarjetaClara,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: XoloyColors.adobeRidge.withValues(alpha: 0.2),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Image.asset(
                'assets/icono_xolo.png',
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(
                  color: XoloyColors.tarjetaClara,
                  child: const Center(
                    child: Text(
                      'X',
                      style: TextStyle(
                        fontSize: 48,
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
            'Xoloy',
            style: TextStyle(
              color: XoloyColors.desertBloom,
              fontSize: 32,
              fontWeight: FontWeight.bold,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Comercio local · Cobra sin comisiones',
            style: TextStyle(color: XoloyColors.desertOasis, fontSize: 14),
          ),
        ],
      ),
    );
  }
}

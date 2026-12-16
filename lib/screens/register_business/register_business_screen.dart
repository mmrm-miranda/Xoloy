import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/accesibilidad_provider.dart';
import '../../core/theme/xoloy_colors.dart';
import 'widgets/register_business_header.dart';
import 'widgets/registro_negocio_contenido.dart';

/// Registro de negocio: nombre, categoría, WhatsApp, dirección opcional y
/// la pregunta de reservas/adelantos. Todo se guarda localmente con un
/// `empresa_id` y de aquí se entra al panel de tienda.
///
/// La lógica vive en [RegistroNegocioContenido], que también usa el panel
/// dividido de `RegisterScreen`.
class RegisterBusinessScreen extends ConsumerWidget {
  const RegisterBusinessScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final escala = getTextScale(ref.watch(letraGrandeProvider));

    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(escala)),
      child: Scaffold(
        backgroundColor: XoloyColors.desertBloom,
        body: Column(
          children: [
            const RegisterBusinessHeader(),
            const Expanded(
              child: RegistroNegocioContenido(),
            ),
          ],
        ),
      ),
    );
  }
}

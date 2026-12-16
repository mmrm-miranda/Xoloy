import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/accesibilidad_provider.dart';
import '../../core/theme/xoloy_colors.dart';
import '../register/widgets/register_header.dart';
import '../register/widgets/textos_registro.dart';
import 'widgets/registro_usuario_contenido.dart';

/// Registro de usuario: nombre, teléfono opcional, letra grande e intereses.
/// Todo se guarda en el dispositivo con un id local.
///
/// La lógica vive en [RegistroUsuarioContenido], que también usa el panel
/// dividido de `RegisterScreen`.
class RegisterUsuarioScreen extends ConsumerWidget {
  const RegisterUsuarioScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final escala = getTextScale(ref.watch(letraGrandeProvider));

    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(escala)),
      child: Scaffold(
        backgroundColor: XoloyColors.desertBloom,
        body: Column(
          children: [
            RegisterHeader(
              titulo: tituloRegistroUsuario,
              subtitulo: subtituloRegistroUsuario,
              onBack: () => Navigator.pop(context),
            ),
            const Expanded(
              child: SafeArea(
                top: false,
                child: RegistroUsuarioContenido(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

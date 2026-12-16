import 'package:flutter/material.dart';
import '../../register/widgets/register_header.dart';

/// Encabezado del login.
///
/// Reutiliza `RegisterHeader` —la misma barra Painted Mesa con marca que el
/// registro— con los textos de bienvenida, para que las dos pantallas del
/// flujo se lean como una sola. Sin botón de atrás: el login se abre desde la
/// home y la salida es el botón del sistema.
class LoginHeader extends StatelessWidget {
  const LoginHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return const RegisterHeader(
      titulo: 'Bienvenido de vuelta',
      subtitulo: 'Inicia sesión en tu cuenta',
    );
  }
}

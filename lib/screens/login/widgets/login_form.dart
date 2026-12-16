import 'package:flutter/material.dart';
import '../../../core/theme/xoloy_colors.dart';

/// Formulario de acceso: el lado derecho del login en panel dividido.
///
/// Mismo marco que los cuerpos de registro (`RegistroUsuarioContenido`):
/// scroll propio, centrado y con ancho máximo 640, para que encaje en la
/// columna de la derecha y también en la banda apilada de pantalla angosta.
/// La lógica (controladores, validación, callbacks) vive en `LoginScreen`;
/// aquí solo se pinta.
class LoginForm extends StatefulWidget {
  final TextEditingController emailController;
  final TextEditingController passwordController;
  final VoidCallback onLogin;
  final VoidCallback onForgotPassword;
  final VoidCallback onRegister;

  /// Opcional: se pinta al final del formulario, dentro del mismo centrado
  /// (p. ej. el indicador de carga y el botón de acceso por voz).
  final Widget? pie;

  const LoginForm({
    super.key,
    required this.emailController,
    required this.passwordController,
    required this.onLogin,
    required this.onForgotPassword,
    required this.onRegister,
    this.pie,
  });

  @override
  State<LoginForm> createState() => _LoginFormState();
}

class _LoginFormState extends State<LoginForm> {
  bool _obscurePassword = true;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, limits) {
        // Mismo corte de 720 y mismos márgenes que los formularios de
        // registro, para que los campos queden alineados con el resto.
        final esAncho = limits.maxWidth >= 720;

        return SingleChildScrollView(
          padding: EdgeInsets.symmetric(
            horizontal: esAncho ? 40 : 20,
            vertical: 24,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _etiqueta('Correo electrónico'),
                  TextField(
                    controller: widget.emailController,
                    keyboardType: TextInputType.emailAddress,
                    style: const TextStyle(
                      fontSize: 16,
                      color: XoloyColors.textoOscuro,
                    ),
                    decoration: const InputDecoration(
                      hintText: 'tucorreo@ejemplo.com',
                    ),
                  ),
                  const SizedBox(height: 22),
                  _etiqueta('Contraseña'),
                  TextField(
                    controller: widget.passwordController,
                    obscureText: _obscurePassword,
                    style: const TextStyle(
                      fontSize: 16,
                      color: XoloyColors.textoOscuro,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Tu contraseña',
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_off
                              : Icons.visibility,
                          color: XoloyColors.grisXolo,
                        ),
                        onPressed: () =>
                            setState(() => _obscurePassword = !_obscurePassword),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  GestureDetector(
                    onTap: widget.onForgotPassword,
                    child: const Text(
                      '¿Olvidaste tu contraseña?',
                      style: TextStyle(
                        color: XoloyColors.adobeRidge,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: widget.onLogin,
                      child: const Text('Iniciar sesión'),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Center(
                    child: RichText(
                      text: TextSpan(
                        style: const TextStyle(
                          fontSize: 13,
                          color: XoloyColors.grisXolo,
                        ),
                        children: [
                          const TextSpan(text: '¿No tienes cuenta? '),
                          WidgetSpan(
                            child: GestureDetector(
                              onTap: widget.onRegister,
                              child: const Text(
                                'Regístrate gratis',
                                style: TextStyle(
                                  color: XoloyColors.canyonRust,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (widget.pie != null) ...[
                    const SizedBox(height: 16),
                    widget.pie!,
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// Etiqueta visible del campo, con el mismo estilo y separación que en el
  /// formulario de registro (`RegisterUsuarioForm`), para que los dos
  /// formularios del flujo se lean igual.
  Widget _etiqueta(String texto) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(
          texto,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: XoloyColors.textoOscuro,
          ),
        ),
      );
}

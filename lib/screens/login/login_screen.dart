import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/accesibilidad_provider.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/theme/xoloy_colors.dart';
import '../register/register_screen.dart';
import '../register/widgets/panel_ilustracion.dart';
import 'widgets/login_header.dart';
import 'widgets/login_form.dart';
import 'widgets/voice_login_button.dart';

/// Login en panel dividido: misma estética que `RegisterScreen` — a la
/// izquierda el panel de ilustración (fijo, sin switch de modo) y, sobre el
/// fondo de color, el formulario de acceso a la derecha. En pantallas
/// angostas (<720 px) el panel se apila arriba igual que en el registro.
///
/// La lógica de acceso no cambia: `_handleLogin`, los providers, la
/// validación de campos, el botón de voz y el enlace a registro siguen igual;
/// solo cambia el marco visual.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    final correo = _emailController.text.trim();
    final password = _passwordController.text;
    if (correo.isEmpty || password.isEmpty) {
      _showError('Ingresa correo y contraseña');
      return;
    }
    setState(() => _loading = true);
    try {
      // TODO: implementar autenticación real (Supabase Auth)
      await ref.read(authProvider.notifier).login();
      _goHome('temp-user-id');
    } catch (e) {
      if (mounted) _showError(e.toString().replaceAll('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _goHome(String userId) {
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: XoloyColors.canyonRust),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Misma escala que el resto del flujo: el control "Aa" de la home aplica
    // también aquí, envolviendo encabezado, panel y formulario.
    final escala = getTextScale(ref.watch(letraGrandeProvider));

    return MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: TextScaler.linear(escala)),
      child: Scaffold(
        backgroundColor: XoloyColors.desertBloom,
        body: Column(
          children: [
            const LoginHeader(),
            Expanded(
              child: SafeArea(
                top: false,
                child: LayoutBuilder(
                  builder: (context, limits) {
                    // Mismo corte de 720 que RegisterScreen.
                    final esAncho = limits.maxWidth >= 720;

                    // En angosto va en modo compacto (banda de alto fijo):
                    // la versión de panel completo mide el alto disponible y
                    // en una columna sin `Expanded` ese alto es infinito.
                    final panel = PanelIlustracion(
                      asset: 'assets/principal_u.png',
                      titulo: 'Tu cuenta Xoloy',
                      descripcion: 'Entra para ver tus cotizaciones, tus '
                          'compras y tus cobros en un solo lugar.',
                      iconoRespaldo: Icons.person_outline_rounded,
                      compacto: !esAncho,
                    );

                    final formulario = LoginForm(
                      emailController: _emailController,
                      passwordController: _passwordController,
                      onLogin: _loading ? () {} : _handleLogin,
                      onForgotPassword: () {},
                      onRegister: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const RegisterScreen(),
                        ),
                      ),
                      pie: Column(
                        children: [
                          if (_loading)
                            const Padding(
                              padding: EdgeInsets.only(bottom: 16),
                              child: Center(
                                child: CircularProgressIndicator(
                                  color: XoloyColors.canyonRust,
                                ),
                              ),
                            ),
                          VoiceLoginButton(onTap: () {}),
                        ],
                      ),
                    );

                    if (esAncho) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(flex: 4, child: panel),
                          Expanded(flex: 6, child: formulario),
                        ],
                      );
                    }

                    // Angosto: la ilustración se apila arriba y el formulario
                    // ocupa el resto con su propio scroll (mismo armazón que
                    // RegisterScreen angosto).
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        panel,
                        Expanded(child: formulario),
                      ],
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

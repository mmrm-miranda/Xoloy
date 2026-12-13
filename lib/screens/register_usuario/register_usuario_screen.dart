import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/accesibilidad_provider.dart';
import '../../core/providers/perfil_provider.dart';
import '../../core/theme/xoloy_colors.dart';
import '../../core/utils/validadores.dart';
import '../register/widgets/register_header.dart';
import 'widgets/register_usuario_form.dart';

/// Registro de usuario: nombre, teléfono opcional, letra grande e intereses.
/// Todo se guarda en el dispositivo con un id local.
class RegisterUsuarioScreen extends ConsumerStatefulWidget {
  const RegisterUsuarioScreen({super.key});

  @override
  ConsumerState<RegisterUsuarioScreen> createState() => _RegisterUsuarioScreenState();
}

class _RegisterUsuarioScreenState extends ConsumerState<RegisterUsuarioScreen> {
  final _nombreController = TextEditingController();
  final _telefonoController = TextEditingController();
  final Set<String> _intereses = {};
  bool _guardando = false;

  @override
  void dispose() {
    _nombreController.dispose();
    _telefonoController.dispose();
    super.dispose();
  }

  void _alternarInteres(String interes) {
    setState(() {
      if (!_intereses.remove(interes)) _intereses.add(interes);
    });
  }

  void _mostrarError(String mensaje) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensaje), backgroundColor: XoloyColors.canyonRust),
    );
  }

  Future<void> _guardarPerfil() async {
    final nombre = _nombreController.text.trim();
    if (nombre.isEmpty) {
      _mostrarError('Pon tu nombre o apodo para continuar');
      return;
    }

    final telefono = _telefonoController.text.trim();
    final errorTelefono = validarTelefono(telefono);
    if (errorTelefono != null) {
      _mostrarError(errorTelefono);
      return;
    }

    setState(() => _guardando = true);
    try {
      await ref.read(perfilUsuarioProvider.notifier).guardar(
            nombre: nombre,
            telefono: telefono,
            intereses: _intereses.toList(),
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Listo, ya tienes tu perfil en Xoloy'),
          backgroundColor: XoloyColors.sagebrush,
        ),
      );
      // De vuelta a la pantalla de inicio, ya en modo visitante registrado.
      Navigator.popUntil(context, (route) => route.isFirst);
    } catch (e) {
      if (mounted) _mostrarError('No pude guardar tu perfil: $e');
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final escala = getTextScale(ref.watch(letraGrandeProvider));

    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(escala)),
      child: Scaffold(
        backgroundColor: XoloyColors.desertBloom,
        body: Column(
          children: [
            RegisterHeader(
              titulo: 'Crea tu perfil',
              subtitulo: 'Solo lo necesario para empezar. Toma menos de un minuto.',
              onBack: () => Navigator.pop(context),
            ),
            Expanded(
              child: SafeArea(
                top: false,
                child: LayoutBuilder(
                  builder: (context, limits) {
                    final esAncho = limits.maxWidth >= 720;
                    return SingleChildScrollView(
                      padding: EdgeInsets.symmetric(
                        horizontal: esAncho ? 40 : 20,
                        vertical: 24,
                      ),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 640),
                          child: RegisterUsuarioForm(
                            nombreController: _nombreController,
                            telefonoController: _telefonoController,
                            intereses: _intereses,
                            onInteresChanged: _alternarInteres,
                            onGuardar: _guardando ? () {} : _guardarPerfil,
                            guardando: _guardando,
                          ),
                        ),
                      ),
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

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/perfil_provider.dart';
import '../../../core/theme/xoloy_colors.dart';
import '../../../core/utils/validadores.dart';
import 'register_usuario_form.dart';

/// Cuerpo del registro de usuario: controladores, validación con
/// `validarTelefono`, guardado del perfil y el formulario.
///
/// No lleva Scaffold ni encabezado: el marco lo decide quien lo monta
/// (`RegisterUsuarioScreen` o el panel dividido de `RegisterScreen`), así la
/// lógica de guardado vive en un solo lugar y las dos pantallas se
/// comportan igual.
class RegistroUsuarioContenido extends ConsumerStatefulWidget {
  /// Opcional: se pinta al final del formulario, dentro del mismo centrado
  /// (p. ej. el enlace para seguir explorando como visitante).
  final Widget? pie;

  const RegistroUsuarioContenido({super.key, this.pie});

  @override
  ConsumerState<RegistroUsuarioContenido> createState() =>
      RegistroUsuarioContenidoState();
}

/// Estado de [RegistroUsuarioContenido]: guarda lo que el usuario escribe y
/// sabe si hay algo que se perdería al descartar el formulario.
class RegistroUsuarioContenidoState
    extends ConsumerState<RegistroUsuarioContenido> {
  final _nombreController = TextEditingController();
  final _telefonoController = TextEditingController();
  final Set<String> _intereses = {};
  bool _guardando = false;

  /// true si el formulario tiene algo escrito (nombre, teléfono o algún
  /// interés elegido). Lo consulta `RegisterScreen` antes de cambiar de modo
  /// para avisar que ese contenido se borraría.
  bool get hayDatosEscritos =>
      _nombreController.text.trim().isNotEmpty ||
      _telefonoController.text.trim().isNotEmpty ||
      _intereses.isNotEmpty;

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
      // Al usuario le llega un mensaje genérico; el detalle queda en la
      // consola y solo como tipo de error, porque el mensaje de la excepción
      // puede traer datos del usuario (teléfono, nombre).
      debugPrint('No se pudo guardar el perfil (${e.runtimeType}).');
      if (mounted) {
        _mostrarError('No pude guardar tu perfil. Intenta de nuevo.');
      }
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, limits) {
        // Mismo corte de 720 y mismos márgenes que siempre tuvo esta
        // pantalla; la tarjeta del interruptor en RegisterScreen los repite
        // para quedar alineada con los campos.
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
                  RegisterUsuarioForm(
                    nombreController: _nombreController,
                    telefonoController: _telefonoController,
                    intereses: _intereses,
                    onInteresChanged: _alternarInteres,
                    // RegisterUsuarioForm ya deshabilita el botón con
                    // `guardando`; hace falta pasar el callback real nomás.
                    onGuardar: _guardarPerfil,
                    guardando: _guardando,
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
}

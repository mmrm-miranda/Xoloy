import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/providers/empresa_activa_provider.dart';
import '../core/theme/xoloy_colors.dart';
import '../core/widgets/selector_negocio.dart';

/// Pantalla completa que se muestra al cambiar a Modo Tienda: guarda la
/// elección en [empresaActivaProvider] y hace pop(true). Cancelar (botón
/// atrás) hace pop sin seleccionar, y quien llamó decide si de todas formas
/// entra a Modo Tienda o se queda en Usuario.
class SelectorNegocioScreen extends ConsumerWidget {
  const SelectorNegocioScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: XoloyColors.desertBloom,
      appBar: AppBar(title: const Text('Entrar a Modo Tienda')),
      body: SafeArea(
        child: SelectorNegocio(
          onSeleccionado: (empresa) async {
            await ref.read(empresaActivaProvider.notifier).seleccionar(empresa);
            if (context.mounted) Navigator.pop(context, true);
          },
        ),
      ),
    );
  }
}

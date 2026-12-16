import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/accesibilidad_provider.dart';
import '../../../core/theme/xoloy_colors.dart';

class _Interes {
  final String nombre;
  final String asset;
  const _Interes(this.nombre, this.asset);
}

/// Campos del registro de usuario. El interruptor de letra grande escribe
/// directo en `letraGrandeProvider`, así que surte efecto en toda la app.
class RegisterUsuarioForm extends ConsumerWidget {
  final TextEditingController nombreController;
  final TextEditingController telefonoController;
  final Set<String> intereses;
  final ValueChanged<String> onInteresChanged;
  final VoidCallback onGuardar;
  final bool guardando;

  static const List<_Interes> _interesesDisponibles = [
    _Interes('Comida y antojos', 'assets/gastronomia_u.png'),
    _Interes('Servicios y oficios', 'assets/servicios_u.png'),
    _Interes('Compras y tiendas', 'assets/compras_u.png'),
  ];

  const RegisterUsuarioForm({
    super.key,
    required this.nombreController,
    required this.telefonoController,
    required this.intereses,
    required this.onInteresChanged,
    required this.onGuardar,
    required this.guardando,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final letraGrande = ref.watch(letraGrandeProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _etiqueta('Nombre o apodo'),
        TextField(
          controller: nombreController,
          maxLength: 80,
          textCapitalization: TextCapitalization.words,
          keyboardType: TextInputType.name,
          style: const TextStyle(fontSize: 16, color: XoloyColors.textoOscuro),
          decoration: const InputDecoration(
            hintText: 'Ej. Lupita, o tu nombre completo',
            // Sin contador visual: el límite es una red de seguridad para
            // textos interminables, no una medida que haya que vigilar.
            counterText: '',
          ),
        ),
        const SizedBox(height: 22),
        _etiqueta('Teléfono o WhatsApp (opcional)'),
        TextField(
          controller: telefonoController,
          maxLength: 20,
          keyboardType: TextInputType.phone,
          style: const TextStyle(fontSize: 16, color: XoloyColors.textoOscuro),
          decoration: const InputDecoration(
            hintText: 'Ej. 618 123 4567',
            helperText: 'Sirve para las cotizaciones. Acepta 10 dígitos, con o sin +52.',
            helperMaxLines: 2,
            counterText: '',
          ),
        ),
        const SizedBox(height: 22),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: XoloyColors.tarjetaClara,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: XoloyColors.desertLichen),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Letra grande',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: XoloyColors.textoOscuro,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Agrandamos los textos en toda la app para que se lea más fácil.',
                      style: TextStyle(
                        fontSize: 15,
                        color: XoloyColors.adobeRidge,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Semantics(
                label: 'Letra grande',
                child: Switch(
                  value: letraGrande,
                  onChanged: (_) => ref.read(letraGrandeProvider.notifier).toggle(),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        _etiqueta('¿Qué te interesa? (opcional)'),
        const Text(
          'Con eso te mostramos primero lo que te gusta.',
          style: TextStyle(
            fontSize: 15,
            color: XoloyColors.adobeRidge,
            height: 1.35,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final interes in _interesesDisponibles)
              _ChipInteres(
                interes: interes,
                seleccionado: intereses.contains(interes.nombre),
                onTap: () => onInteresChanged(interes.nombre),
              ),
          ],
        ),
        const SizedBox(height: 30),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: guardando ? null : onGuardar,
            child: guardando
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: XoloyColors.desertBloom,
                    ),
                  )
                : const Text(
                    'Guardar y empezar',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                  ),
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }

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

class _ChipInteres extends StatelessWidget {
  final _Interes interes;
  final bool seleccionado;
  final VoidCallback onTap;

  const _ChipInteres({
    required this.interes,
    required this.seleccionado,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: seleccionado,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: seleccionado ? XoloyColors.desertOasis : XoloyColors.desertLichen,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: seleccionado
                  ? XoloyColors.paintedMesa
                  : XoloyColors.adobeRidge.withValues(alpha: 0.5),
              width: seleccionado ? 2 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(
                interes.asset,
                width: 24,
                height: 24,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const Icon(
                  Icons.category_outlined,
                  size: 22,
                  color: XoloyColors.paintedMesa,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                interes.nombre,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: XoloyColors.textoOscuro,
                ),
              ),
              if (seleccionado) ...[
                const SizedBox(width: 6),
                const Icon(
                  Icons.check_circle_rounded,
                  size: 18,
                  color: XoloyColors.canyonRust,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

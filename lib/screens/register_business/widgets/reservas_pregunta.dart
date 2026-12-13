import 'package:flutter/material.dart';
import '../../../core/theme/xoloy_colors.dart';

/// Pregunta clave del registro de negocio: ¿tiene reservas y adelantos?
/// La respuesta se guarda y define qué módulo recibe protagonismo
/// (reservas con anticipo contra cobro rápido en mostrador).
class ReservasPregunta extends StatelessWidget {
  final bool? respuesta;
  final ValueChanged<bool> onCambio;

  const ReservasPregunta({
    super.key,
    required this.respuesta,
    required this.onCambio,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: XoloyColors.tarjetaClara,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: respuesta == null ? XoloyColors.adobeRidge : XoloyColors.canyonRust,
          width: respuesta == null ? 1.5 : 2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '¿Normalmente tienes reservas y adelantos?',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: XoloyColors.textoOscuro,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Con eso sabemos qué mostrar primero en tu tienda.',
            style: TextStyle(
              fontSize: 15,
              color: XoloyColors.adobeRidge,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _BotonRespuesta(
                  etiqueta: 'Sí',
                  activo: respuesta == true,
                  onTap: () => onCambio(true),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _BotonRespuesta(
                  etiqueta: 'No',
                  activo: respuesta == false,
                  onTap: () => onCambio(false),
                ),
              ),
            ],
          ),
          if (respuesta != null) ...[
            const SizedBox(height: 14),
            _Explicacion(tieneReservas: respuesta!),
          ],
        ],
      ),
    );
  }
}

class _BotonRespuesta extends StatelessWidget {
  final String etiqueta;
  final bool activo;
  final VoidCallback onTap;

  const _BotonRespuesta({
    required this.etiqueta,
    required this.activo,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: activo,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            constraints: const BoxConstraints(minHeight: 52),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              color: activo ? XoloyColors.canyonRust : XoloyColors.desertBloom,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: activo ? XoloyColors.canyonRust : XoloyColors.paintedMesa,
                width: 1.5,
              ),
            ),
            child: Text(
              etiqueta,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: activo ? XoloyColors.desertBloom : XoloyColors.paintedMesa,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Explicacion extends StatelessWidget {
  final bool tieneReservas;
  const _Explicacion({required this.tieneReservas});

  @override
  Widget build(BuildContext context) {
    final titulo =
        tieneReservas ? 'Reservas y adelantos primero' : 'Cobro rápido en el mostrador';
    final texto = tieneReservas
        ? 'En tu tienda verás primero las reservas por franja horaria y '
            'podrás cobrar un anticipo antes de confirmar.'
        : 'Priorizamos el cobro directo y los pedidos al momento, sin pasos de más.';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: XoloyColors.desertLichen,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            tieneReservas
                ? Icons.calendar_month_rounded
                : Icons.point_of_sale_rounded,
            color: XoloyColors.paintedMesa,
            size: 26,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: XoloyColors.textoOscuro,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  texto,
                  style: const TextStyle(
                    fontSize: 15,
                    color: XoloyColors.textoOscuro,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

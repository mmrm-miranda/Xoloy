import 'package:flutter/material.dart';
import '../../core/theme/xoloy_colors.dart';

class ResenasScreen extends StatelessWidget {
  const ResenasScreen({super.key});

  static const _demo = [
    _ResenaData('Café de Olla', 'Excelente café y muy buena atención', 5, 'Juan R.'),
    _ResenaData('Artesanías El Alacrán', 'Piezas únicas, calidad increíble', 4, 'María G.'),
    _ResenaData('Gorditas Doña Ale', 'Las mejores gorditas de la zona', 5, 'Carlos M.'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: XoloyColors.desertBloom,
      appBar: AppBar(
        title: const Text('Reseñas verificadas'),
        backgroundColor: XoloyColors.paintedMesa,
        foregroundColor: XoloyColors.desertBloom,
        elevation: 0,
      ),
      body: ListView.separated(
        padding: const EdgeInsets.all(20),
        itemCount: _demo.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (_, i) => _ResenaCard(_demo[i]),
      ),
    );
  }
}

class _ResenaData {
  final String negocio, comentario, autor;
  final int estrellas;
  const _ResenaData(this.negocio, this.comentario, this.estrellas, this.autor);
}

class _ResenaCard extends StatelessWidget {
  final _ResenaData data;
  const _ResenaCard(this.data);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: XoloyColors.tarjetaClara,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: XoloyColors.desertLichen, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(data.negocio,
                    style: const TextStyle(color: XoloyColors.paintedMesa, fontSize: 16, fontWeight: FontWeight.w700)),
              ),
              Row(
                children: List.generate(
                  5,
                  (i) => Icon(
                    i < data.estrellas ? Icons.star_rounded : Icons.star_outline_rounded,
                    size: 16,
                    color: XoloyColors.canyonRust,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(data.comentario, style: const TextStyle(color: XoloyColors.textoOscuro, fontSize: 14, height: 1.4)),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.verified_rounded, size: 14, color: XoloyColors.sagebrush),
              const SizedBox(width: 4),
              Text(data.autor, style: const TextStyle(color: XoloyColors.grisXolo, fontSize: 12, fontWeight: FontWeight.w500)),
            ],
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import '../../../core/theme/xoloy_colors.dart';

class VoiceOrChatCard extends StatelessWidget {
  final VoidCallback onVoice;
  final VoidCallback onChat;

  const VoiceOrChatCard({
    super.key,
    required this.onVoice,
    required this.onChat,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
      decoration: BoxDecoration(
        color: XoloyColors.tarjetaClara,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: XoloyColors.desertLichen, width: 1),
        boxShadow: [
          BoxShadow(
            color: XoloyColors.adobeRidge.withValues(alpha: 0.08),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: XoloyColors.tarjetaClara,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: XoloyColors.adobeRidge.withValues(alpha: 0.1),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: ClipOval(
              child: Image.asset(
                'assets/icono_xolo.png',
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const Icon(Icons.mic, size: 30, color: XoloyColors.canyonRust),
              ),
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            '¿Prefieres hablar?',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: XoloyColors.textoOscuro,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Dinos el nombre y tipo de tu negocio y nosotros\ncapturamos todo',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: XoloyColors.grisXolo),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: onVoice,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: XoloyColors.canyonRust,
                    foregroundColor: XoloyColors.desertBloom,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    elevation: 0,
                  ),
                  child: const Text(
                    'Registrar por voz',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  onPressed: onChat,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: XoloyColors.paintedMesa,
                    foregroundColor: XoloyColors.desertBloom,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    elevation: 0,
                  ),
                  child: const Text(
                    'Chat con asistente',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

import 'package:google_generative_ai/google_generative_ai.dart';
import 'env.dart';

class GeminiService {
  static final GeminiService _instance = GeminiService._internal();
  factory GeminiService() => _instance;
  GeminiService._internal();

  late final GenerativeModel _model;
  late final ChatSession _chat;

  Future<void> init() async {
    _model = GenerativeModel(
      model: 'gemini-2.5-flash',
      apiKey: Env.geminiApiKey,
      systemInstruction: Content.system(
        'Eres el asistente de la app Xoloy, una plataforma para descubrir negocios locales y apoyar el comercio de la comunidad. '
        'Ayuda a los usuarios a encontrar comercios, recomendar lugares y responder preguntas sobre cómo usar la app. '
        'Responde siempre en español de forma concisa y amigable.',
      ),
    );
    _chat = _model.startChat();
  }

  Future<String> sendMessage(String message) async {
    try {
      final response = await _chat.sendMessage(Content.text(message));
      return response.text ?? 'Sin respuesta';
    } catch (e) {
      return 'Error al conectar con Gemini: $e';
    }
  }

  Future<String> askOnce(String prompt) async {
    try {
      final response = await _model.generateContent([Content.text(prompt)]);
      return response.text ?? 'Sin respuesta';
    } catch (e) {
      return 'Error al conectar con Gemini: $e';
    }
  }

  void dispose() {}
}

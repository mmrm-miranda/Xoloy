import 'package:google_generative_ai/google_generative_ai.dart';
import 'env.dart';

class GeminiService {
  /// Texto que se muestra cuando no hay clave de Gemini inyectada.
  static const String mensajeNoConfigurado =
      'El asistente no está configurado en este entorno.';

  static final GeminiService _instance = GeminiService._internal();
  factory GeminiService() => _instance;
  GeminiService._internal();

  GenerativeModel? _model;
  ChatSession? _chat;

  /// true si la clave llegó por `--dart-define`. Sin ella el asistente queda
  /// deshabilitado con un aviso, pero la app arranca normal.
  bool get estaConfigurado => Env.geminiApiKey.isNotEmpty;

  Future<void> init() async {
    final apiKey = Env.geminiApiKey;
    if (apiKey.isEmpty) return;

    final model = GenerativeModel(
      model: 'gemini-2.5-flash',
      apiKey: apiKey,
      systemInstruction: Content.system(
        'Eres el asistente de la app Xoloy, una plataforma para descubrir negocios locales y apoyar el comercio de la comunidad. '
        'Ayuda a los usuarios a encontrar comercios, recomendar lugares y responder preguntas sobre cómo usar la app. '
        'Responde siempre en español de forma concisa y amigable.',
      ),
    );
    _model = model;
    _chat = model.startChat();
  }

  Future<String> sendMessage(String message) async {
    final chat = _chat;
    if (chat == null) return mensajeNoConfigurado;

    try {
      final response = await chat.sendMessage(Content.text(message));
      return response.text ?? 'Sin respuesta';
    } catch (e) {
      return 'Error al conectar con Gemini: $e';
    }
  }

  Future<String> askOnce(String prompt) async {
    final model = _model;
    if (model == null) return mensajeNoConfigurado;

    try {
      final response = await model.generateContent([Content.text(prompt)]);
      return response.text ?? 'Sin respuesta';
    } catch (e) {
      return 'Error al conectar con Gemini: $e';
    }
  }

  void dispose() {}
}

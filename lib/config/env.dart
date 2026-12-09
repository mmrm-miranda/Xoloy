import 'package:flutter_dotenv/flutter_dotenv.dart';

class Env {
  // Mapas y Rutas
  static String get googleMapsApiKey => dotenv.env['GOOGLE_MAPS_API_KEY'] ?? '';
  static String get orsApiKey => dotenv.env['ORS_API_KEY'] ?? '';

  // Gemini AI
  static String get geminiApiKey => dotenv.env['GEMINI_API_KEY'] ?? '';
}

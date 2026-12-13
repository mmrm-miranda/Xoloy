/// Variables de entorno del cliente, inyectadas en build/run.
///
/// Se pasan con `--dart-define-from-file=.env` (Flutter acepta ahí el formato
/// .env) y quedan embebidas como constantes de compilación. NO se empaquetan
/// como asset: antes el `.env` se copiaba a `assets/.env` y quedaba público.
///
/// Las claves privadas (`DATABASE_URL`, `PEY_API_KEY`, `GOOGLE_CLIENT_SECRET`,
/// `SUPABASE_DB_PASSWORD`, `GEMINI_API_KEY`) son solo para el backend y nunca
/// deben pasarse a un build del cliente: en web todo valor inyectado acaba en
/// el JavaScript público.
class Env {
  const Env._();

  /// Geocodificación inversa del registro de negocio.
  static const String googleMapsApiKey =
      String.fromEnvironment('GOOGLE_MAPS_API_KEY', defaultValue: '');

  /// Asistente de IA. Vacía = asistente no configurado, sin crash.
  static const String geminiApiKey =
      String.fromEnvironment('GEMINI_API_KEY', defaultValue: '');
}

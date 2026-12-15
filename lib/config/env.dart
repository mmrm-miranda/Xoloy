/// Variables de entorno del cliente, inyectadas en build/run.
///
/// Se pasan con `--dart-define-from-file=.env` (Flutter acepta ahí el formato
/// .env) y quedan embebidas como constantes de compilación. NO se empaquetan
/// como asset: antes el `.env` se copiaba a `assets/.env` y quedaba público.
///
/// Las claves privadas (`DATABASE_URL`, `PEY_API_KEY`, `GOOGLE_CLIENT_SECRET`,
/// `SUPABASE_DB_PASSWORD`) son solo para el backend y nunca deben pasarse a un
/// build del cliente: en web todo valor inyectado acaba en el JavaScript
/// público. La clave de Gemini vive únicamente en el backend y el cliente le
/// habla a través de `AsistenteService` y `asistenteApiBaseUrl`.
class Env {
  const Env._();

  /// Geocodificación inversa del registro de negocio.
  static const String googleMapsApiKey =
      String.fromEnvironment('GOOGLE_MAPS_API_KEY', defaultValue: '');

  /// URL pública de nuestro backend para el asistente de IA (por ejemplo
  /// `https://api.xoloy.mx`). Vacía = asistente apagado, sin crash.
  ///
  /// En web todo valor inyectado acaba en el JavaScript público, así que aquí
  /// solo puede ir la URL pública de nuestro backend, nunca una clave.
  static const String asistenteApiBaseUrl =
      String.fromEnvironment('ASISTENTE_API_URL', defaultValue: '');

  /// URL del proyecto Supabase. No es secreta: identifica el proyecto, no
  /// da acceso por sí sola (ver [supabasePublishableKey]).
  static const String supabaseUrl =
      String.fromEnvironment('SUPABASE_URL', defaultValue: '');

  /// Clave publicable (anon) de Supabase: segura para el cliente. El acceso
  /// real a los datos lo controlan las políticas de Row Level Security en
  /// la base de datos, no esta clave.
  static const String supabasePublishableKey =
      String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY', defaultValue: '');
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Tienda fija con la que el modo tienda crea la cuenta: hoy "Café Xolo",
/// una fila real de la tabla `empresas`. El panel de registro la muestra y,
/// al entrar, liga el dispositivo a esa empresa para que el POS opere con su
/// catálogo real (ver [empresaActivaProvider]).
class TiendaFija {
  const TiendaFija({
    required this.id,
    required this.nombre,
    required this.categoria,
    required this.direccion,
  });

  /// `id` de la fila en `empresas`: es lo que se guarda como empresa activa.
  final String id;

  /// `nombre` de la fila, p. ej. "Café Xolo".
  final String nombre;

  /// `categoria_principal` de la fila, p. ej. "Cafetería".
  final String categoria;

  /// `direccion` de la fila (puede venir vacía desde la BD).
  final String direccion;
}

/// Slug de la tienda fija en la tabla `empresas`.
const String slugTiendaFija = 'cafe-xolo';

/// Fuente de datos de la tienda fija.
///
/// Va aparte de la implementación con Supabase para poder sustituirla en
/// tests con `tiendaFijaRepositoryProvider.overrideWithValue(...)` sin tocar
/// la red ni inicializar Supabase.
abstract class TiendaFijaRepository {
  /// Devuelve la tienda fija o `null` si no existe fila con ese slug.
  /// Lanza si la consulta falla (sin conexión, Supabase sin inicializar,
  /// error del servidor).
  Future<TiendaFija?> cargar();
}

/// Implementación real: consulta pública de `empresas` (RLS de lectura
/// anónima ya existe para el catálogo). Mismo patrón de consulta que usa
/// `PosScreen` para el selector de negocios.
class SupabaseTiendaFijaRepository implements TiendaFijaRepository {
  @override
  Future<TiendaFija?> cargar() async {
    final fila = await Supabase.instance.client
        .from('empresas')
        .select('id, nombre, categoria_principal, direccion')
        .eq('slug', slugTiendaFija)
        .maybeSingle();
    if (fila == null) return null;
    return TiendaFija(
      id: fila['id'] as String,
      nombre: fila['nombre'] as String,
      categoria: fila['categoria_principal'] as String,
      direccion: (fila['direccion'] as String?) ?? '',
    );
  }
}

/// Fuente por defecto de la tienda fija. En tests se sustituye por una
/// implementación falsa para no depender de Supabase ni de la red.
final tiendaFijaRepositoryProvider = Provider<TiendaFijaRepository>(
  (ref) => SupabaseTiendaFijaRepository(),
);

import 'package:xoloy/core/providers/tienda_fija_provider.dart';

/// Tienda fija de ejemplo con datos ficticios: la que devuelven los fakes
/// de este archivo. Ninguna fila real de `empresas`.
const TiendaFija tiendaFijaDeEjemplo = TiendaFija(
  id: 'tienda-test-0001',
  nombre: 'Café de Prueba Xoloy',
  categoria: 'Cafetería',
  direccion: 'Calle Ficticia 123, Colonia Inventada',
);

/// Repositorio falso que siempre devuelve [tiendaFijaDeEjemplo].
///
/// Se sustituye en tests con
/// `tiendaFijaRepositoryProvider.overrideWithValue(const TiendaFijaFake())`
/// para no tocar Supabase ni la red.
class TiendaFijaFake implements TiendaFijaRepository {
  const TiendaFijaFake({this.tienda = tiendaFijaDeEjemplo});

  /// Tienda que `cargar()` devuelve; `null` simula la ausencia de fila.
  final TiendaFija? tienda;

  @override
  Future<TiendaFija?> cargar() async => tienda;
}

/// Repositorio falso que falla al consultar, para ejercitar el estado de
/// error del panel (aviso + reintento, sin crash).
class TiendaFijaQueFalla implements TiendaFijaRepository {
  const TiendaFijaQueFalla();

  @override
  Future<TiendaFija?> cargar() async {
    throw Exception('fallo de red simulado (test)');
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Negocio real de Supabase que el POS está operando: distinto de
/// [perfilNegocioProvider], que guarda datos solo en el dispositivo y no
/// está ligado a una fila real de `empresas`. Mientras no exista registro
/// de negocio con Supabase Auth (fase de autenticación, pieza aparte), el
/// POS necesita operar sobre un negocio real para vender del catálogo real
/// y cobrar con QR real — por eso se elige de la lista de negocios ya
/// cargados en vez de registrarse.
class EmpresaActiva {
  const EmpresaActiva({required this.id, required this.nombre});

  final String id;
  final String nombre;
}

final empresaActivaProvider =
    NotifierProvider<EmpresaActivaNotifier, EmpresaActiva?>(
      EmpresaActivaNotifier.new,
    );

class EmpresaActivaNotifier extends Notifier<EmpresaActiva?> {
  static const _claveId = 'empresaActivaId';
  static const _claveNombre = 'empresaActivaNombre';

  @override
  EmpresaActiva? build() {
    _cargar();
    return null;
  }

  Future<void> _cargar() async {
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getString(_claveId);
    final nombre = prefs.getString(_claveNombre);
    if (id == null || nombre == null) return;
    state = EmpresaActiva(id: id, nombre: nombre);
  }

  Future<void> seleccionar(EmpresaActiva empresa) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_claveId, empresa.id);
    await prefs.setString(_claveNombre, empresa.nombre);
    state = empresa;
  }

  Future<void> limpiar() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_claveId);
    await prefs.remove(_claveNombre);
    state = null;
  }
}

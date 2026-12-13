import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Perfil del usuario registrado. Se guarda en el dispositivo (sin backend).
final perfilUsuarioProvider =
    NotifierProvider<PerfilUsuarioNotifier, PerfilUsuario?>(PerfilUsuarioNotifier.new);

/// Perfil del negocio registrado (la "empresa"). También local.
final perfilNegocioProvider =
    NotifierProvider<PerfilNegocioNotifier, PerfilNegocio?>(PerfilNegocioNotifier.new);

class PerfilUsuario {
  const PerfilUsuario({
    required this.id,
    required this.nombre,
    this.telefono = '',
    this.intereses = const [],
  });

  final String id;
  final String nombre;
  final String telefono;
  final List<String> intereses;
}

class PerfilNegocio {
  const PerfilNegocio({
    required this.id,
    required this.nombre,
    required this.tipo,
    this.whatsapp = '',
    this.direccion = '',
    this.tieneReservas = false,
  });

  final String id;
  final String nombre;
  final String tipo;
  final String whatsapp;
  final String direccion;
  final bool tieneReservas;
}

class PerfilUsuarioNotifier extends Notifier<PerfilUsuario?> {
  @override
  PerfilUsuario? build() {
    _cargar();
    return null;
  }

  Future<void> _cargar() async {
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getString('usuarioId');
    final nombre = prefs.getString('usuarioNombre');
    if (id == null || nombre == null) return;
    final intereses = prefs.getString('usuarioIntereses') ?? '';
    state = PerfilUsuario(
      id: id,
      nombre: nombre,
      telefono: prefs.getString('usuarioTelefono') ?? '',
      intereses: intereses.split('|').where((dato) => dato.isNotEmpty).toList(),
    );
  }

  Future<PerfilUsuario> guardar({
    required String nombre,
    String telefono = '',
    List<String> intereses = const [],
  }) async {
    final prefs = await SharedPreferences.getInstance();
    // El id no se regenera si ya existe: así las cotizaciones y reseñas
    // siguen apuntando a la misma persona.
    final id = prefs.getString('usuarioId') ?? _nuevoId('u');
    await prefs.setString('usuarioId', id);
    await prefs.setString('usuarioNombre', nombre);
    await prefs.setString('usuarioTelefono', telefono);
    await prefs.setString('usuarioIntereses', intereses.join('|'));

    final perfil = PerfilUsuario(
      id: id,
      nombre: nombre,
      telefono: telefono,
      intereses: intereses,
    );
    state = perfil;
    return perfil;
  }
}

class PerfilNegocioNotifier extends Notifier<PerfilNegocio?> {
  @override
  PerfilNegocio? build() {
    _cargar();
    return null;
  }

  Future<void> _cargar() async {
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getString('empresaId');
    final nombre = prefs.getString('empresaNombre');
    if (id == null || nombre == null) return;
    state = PerfilNegocio(
      id: id,
      nombre: nombre,
      tipo: prefs.getString('empresaTipo') ?? '',
      whatsapp: prefs.getString('empresaWhatsapp') ?? '',
      direccion: prefs.getString('empresaDireccion') ?? '',
      tieneReservas: prefs.getBool('empresaTieneReservas') ?? false,
    );
  }

  Future<PerfilNegocio> guardar({
    required String nombre,
    required String tipo,
    String whatsapp = '',
    String direccion = '',
    required bool tieneReservas,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getString('empresaId') ?? _nuevoId('e');
    await prefs.setString('empresaId', id);
    await prefs.setString('empresaNombre', nombre);
    await prefs.setString('empresaTipo', tipo);
    await prefs.setString('empresaWhatsapp', whatsapp);
    await prefs.setString('empresaDireccion', direccion);
    await prefs.setBool('empresaTieneReservas', tieneReservas);

    final perfil = PerfilNegocio(
      id: id,
      nombre: nombre,
      tipo: tipo,
      whatsapp: whatsapp,
      direccion: direccion,
      tieneReservas: tieneReservas,
    );
    state = perfil;
    return perfil;
  }

  /// true si ya hay un negocio guardado en este dispositivo.
  /// Sirve para que el modo demo no pise un registro real.
  Future<bool> existe() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('empresaId') != null;
  }
}

/// Id local: marca de tiempo + número aleatorio, en texto.
String _nuevoId(String prefijo) {
  final marca = DateTime.now().millisecondsSinceEpoch;
  final azar = Random.secure().nextInt(999999).toString().padLeft(6, '0');
  return '${prefijo}_$marca$azar';
}

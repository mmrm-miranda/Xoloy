import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'env.dart';

/// Alta/edición del catálogo real de un negocio (categorías y productos)
/// contra el backend, que escribe directo en la misma base de Supabase que
/// lee el cliente. Útil mientras no exista registro de negocio con Supabase
/// Auth: el POS ([PosScreen]) permite cargar el inventario real de un
/// negocio ya elegido en vez de dejarlo vacío.
class CatalogoService {
  CatalogoService._();
  static final CatalogoService instance = CatalogoService._();
  factory CatalogoService() => instance;

  static const Duration _timeout = Duration(seconds: 20);

  String get _baseUrl {
    final base = Env.asistenteApiBaseUrl.trim();
    return base.endsWith('/') ? base.substring(0, base.length - 1) : base;
  }

  bool get estaConfigurado => _baseUrl.isNotEmpty;

  Future<Map<String, dynamic>?> _post(
    String ruta,
    Map<String, dynamic> body,
  ) async {
    if (!estaConfigurado) return null;
    final client = http.Client();
    try {
      final response = await client
          .post(
            Uri.parse('$_baseUrl$ruta'),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(_timeout);
      if (response.statusCode != 201) {
        debugPrint(
          'CATALOGO_ERROR post $ruta status=${response.statusCode} body=${response.body}',
        );
        return null;
      }
      final cuerpo = jsonDecode(utf8.decode(response.bodyBytes));
      return cuerpo is Map<String, dynamic> ? cuerpo : null;
    } catch (error) {
      debugPrint('CATALOGO_ERROR post $ruta: $error');
      return null;
    } finally {
      client.close();
    }
  }

  Future<Map<String, dynamic>?> _patch(
    String ruta,
    Map<String, dynamic> body,
  ) async {
    if (!estaConfigurado) return null;
    final client = http.Client();
    try {
      final response = await client
          .patch(
            Uri.parse('$_baseUrl$ruta'),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(_timeout);
      if (response.statusCode != 200) {
        debugPrint(
          'CATALOGO_ERROR patch $ruta status=${response.statusCode} body=${response.body}',
        );
        return null;
      }
      final cuerpo = jsonDecode(utf8.decode(response.bodyBytes));
      return cuerpo is Map<String, dynamic> ? cuerpo : null;
    } catch (error) {
      debugPrint('CATALOGO_ERROR patch $ruta: $error');
      return null;
    } finally {
      client.close();
    }
  }

  /// Crea una categoría real para [empresaId]. Regresa la fila creada
  /// (con su `id`) o null si falló.
  Future<Map<String, dynamic>?> crearCategoria({
    required String empresaId,
    required String nombre,
  }) {
    return _post('/api/empresas/$empresaId/categorias', {'nombre': nombre});
  }

  /// Crea un producto real para [empresaId] dentro de [categoriaId].
  Future<Map<String, dynamic>?> crearProducto({
    required String empresaId,
    required String categoriaId,
    required String nombre,
    required double precioMxn,
    String descripcion = '',
    bool disponible = true,
    int? stock,
    double? costoMxn,
  }) {
    return _post('/api/empresas/$empresaId/productos', {
      'categoriaId': categoriaId,
      'nombre': nombre,
      'precioMxn': precioMxn,
      'descripcion': descripcion,
      'disponible': disponible,
      if (stock != null) 'stock': stock,
      if (costoMxn != null) 'costoMxn': costoMxn,
    });
  }

  /// Actualiza nombre/precio/disponibilidad/stock/costo de un producto ya
  /// existente.
  Future<Map<String, dynamic>?> actualizarProducto({
    required String empresaId,
    required String productoId,
    String? nombre,
    double? precioMxn,
    bool? disponible,
    int? stock,
    double? costoMxn,
  }) {
    final cambios = <String, dynamic>{
      if (nombre != null) 'nombre': nombre,
      if (stock != null) 'stock': stock,
      if (costoMxn != null) 'costoMxn': costoMxn,
      if (precioMxn != null) 'precioMxn': precioMxn,
      if (disponible != null) 'disponible': disponible,
    };
    return _patch('/api/empresas/$empresaId/productos/$productoId', cambios);
  }
}

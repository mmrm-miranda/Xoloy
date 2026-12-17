import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'env.dart';

/// Resultado de generar un QR CoDi real contra el backend (que a su vez
/// llama a `api.pey.mx`). A diferencia del asistente, esto mueve dinero de
/// verdad si alguien lo escanea y paga.
class ResultadoQr {
  const ResultadoQr({
    required this.pedidoId,
    required this.codiQrId,
    required this.qr,
    required this.montoMxn,
    required this.concepto,
    this.numRef,
    this.expiresAt,
  });

  final String pedidoId;
  final String codiQrId;

  /// Forma del payload del QR tal como lo devuelve Pey. No se tiene
  /// certeza documentada de su forma exacta (string base64, URL de imagen
  /// o texto del QR) sin haberlo probado contra la API real, así que quien
  /// lo pinta ([_QrPedido]) lo maneja de forma defensiva por tipo.
  final Object? qr;

  final double montoMxn;
  final String concepto;
  final String? numRef;
  final String? expiresAt;

  factory ResultadoQr.fromJson(Map<String, dynamic> json) => ResultadoQr(
    pedidoId: json['pedidoId'] as String,
    codiQrId: json['codiQrId'] as String,
    qr: json['qr'],
    montoMxn: (json['montoMxn'] as num).toDouble(),
    concepto: json['concepto'] as String? ?? '',
    numRef: json['numRef'] as String?,
    expiresAt: json['expiresAt'] as String?,
  );
}

/// Estado actual de un pedido, para hacer polling hasta que Pey confirme el
/// pago (vía su webhook al backend).
class EstadoPedido {
  const EstadoPedido({required this.estado, required this.totalMxn});

  /// 'pendiente_pago' | 'pagado' | 'cancelado' | 'entregado'.
  final String estado;
  final double totalMxn;

  bool get pagado => estado == 'pagado';

  factory EstadoPedido.fromJson(Map<String, dynamic> json) => EstadoPedido(
    estado: json['estado'] as String,
    totalMxn: (json['total_mxn'] as num).toDouble(),
  );
}

/// Un pedido real de un negocio, para la sección "Ventas" del POS. No trae
/// nombre/teléfono del cliente porque `pedidos` no los guarda (no hay
/// cuentas de usuario todavía): solo lo que el propio pedido sabe de sí
/// mismo.
class VentaReal {
  const VentaReal({
    required this.id,
    required this.origen,
    required this.totalMxn,
    required this.estado,
    required this.creadoEn,
    this.numRef,
  });

  final String id;

  /// 'web' | 'pos'.
  final String origen;
  final double totalMxn;

  /// 'pendiente_pago' | 'pagado' | 'cancelado' | 'entregado'.
  final String estado;
  final String? numRef;
  final DateTime creadoEn;

  factory VentaReal.fromJson(Map<String, dynamic> json) => VentaReal(
    id: json['id'] as String,
    origen: json['origen'] as String,
    totalMxn: (json['total_mxn'] as num).toDouble(),
    estado: json['estado'] as String,
    numRef: json['num_ref'] as String?,
    creadoEn: DateTime.parse(json['creado_en'] as String),
  );
}

/// Cliente del cobro real (CoDi vía Pey) en el backend. Nunca lanza: regresa
/// null en cualquier falla y deja el detalle solo en el log, igual que
/// [AsistenteService].
class PagosService {
  PagosService._();
  static final PagosService instance = PagosService._();
  factory PagosService() => instance;

  static const Duration _timeout = Duration(seconds: 20);

  String get _baseUrl {
    final base = Env.asistenteApiBaseUrl.trim();
    return base.endsWith('/') ? base.substring(0, base.length - 1) : base;
  }

  bool get estaConfigurado => _baseUrl.isNotEmpty;

  /// Genera un QR CoDi real para [empresaId] con [items] (cada uno
  /// `{productoId, cantidad}`; el backend vuelve a cotizar contra su propio
  /// catálogo, nunca confía en un precio que mande el cliente).
  ///
  /// [origen] distingue venta web (cliente pidiendo) de POS (negocio
  /// cobrando en el momento) para las finanzas del negocio; usa el mismo
  /// endpoint público que la venta web porque `/api/pos/cobrar` requiere
  /// sesión autenticada, que todavía no existe (fase de autenticación).
  Future<ResultadoQr?> generarQr({
    required String empresaId,
    required List<Map<String, dynamic>> items,
    String? concepto,
    String origen = 'web',
  }) async {
    if (!estaConfigurado) return null;
    final client = http.Client();
    try {
      final response = await client
          .post(
            Uri.parse('$_baseUrl/api/pagos/qr'),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'empresaId': empresaId,
              'items': items,
              if (concepto != null) 'concepto': concepto,
              'origen': origen,
            }),
          )
          .timeout(_timeout);
      if (response.statusCode != 201) {
        debugPrint(
          'PAGOS_ERROR generarQr status=${response.statusCode} body=${response.body}',
        );
        return null;
      }
      final cuerpo = jsonDecode(utf8.decode(response.bodyBytes));
      if (cuerpo is! Map<String, dynamic>) return null;
      return ResultadoQr.fromJson(cuerpo);
    } catch (error) {
      debugPrint('PAGOS_ERROR generarQr: $error');
      return null;
    } finally {
      client.close();
    }
  }

  /// Consulta el estado actual del pedido (para hacer polling).
  Future<EstadoPedido?> consultarEstado(String pedidoId) async {
    if (!estaConfigurado) return null;
    final client = http.Client();
    try {
      final response = await client
          .get(Uri.parse('$_baseUrl/api/pedidos/$pedidoId/estado'))
          .timeout(_timeout);
      if (response.statusCode != 200) return null;
      final cuerpo = jsonDecode(utf8.decode(response.bodyBytes));
      if (cuerpo is! Map<String, dynamic>) return null;
      return EstadoPedido.fromJson(cuerpo);
    } catch (error) {
      debugPrint('PAGOS_ERROR consultarEstado: $error');
      return null;
    } finally {
      client.close();
    }
  }

  /// Últimos pedidos reales de [empresaId], para la sección "Ventas" del
  /// POS. Regresa `[]` (no null) si falló, para que la pantalla muestre
  /// "sin ventas" en vez de un estado de error distinto al de lista vacía.
  Future<List<VentaReal>> listarVentas(String empresaId) async {
    if (!estaConfigurado) return [];
    final client = http.Client();
    try {
      final response = await client
          .get(Uri.parse('$_baseUrl/api/empresas/$empresaId/pedidos'))
          .timeout(_timeout);
      if (response.statusCode != 200) return [];
      final cuerpo = jsonDecode(utf8.decode(response.bodyBytes));
      if (cuerpo is! List) return [];
      return cuerpo
          .cast<Map<String, dynamic>>()
          .map(VentaReal.fromJson)
          .toList();
    } catch (error) {
      debugPrint('PAGOS_ERROR listarVentas: $error');
      return [];
    } finally {
      client.close();
    }
  }
}

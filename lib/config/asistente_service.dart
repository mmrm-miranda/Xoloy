import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'env.dart';

/// Intención con la que se le habla al asistente del backend.
enum IntentAsistente {
  /// Conversación general sobre la app y los negocios de la comunidad,
  /// hablando con un comprador.
  chatGeneral('chat_general'),

  /// Conversación general, pero hablando con el dueño/encargado de un
  /// negocio: ayuda a vender, no a comprar.
  chatTienda('chat_tienda'),

  /// Recopilar los datos necesarios para registrar un negocio.
  registroNegocio('registro_negocio');

  const IntentAsistente(this.valorApi);

  /// Valor que el backend espera en el campo `intent`.
  final String valorApi;
}

/// Un turno de la conversación: el texto y quién lo escribió.
class MensajeAsistente {
  /// Crea un turno de la conversación.
  const MensajeAsistente({required this.texto, required this.deUsuario});

  /// Texto del turno tal como lo escribió (o respondió) alguien.
  final String texto;

  /// true si el turno lo escribió la persona y no el asistente.
  final bool deUsuario;

  /// Turno en el formato que espera el backend.
  Map<String, String> aJson() => {
    'rol': deUsuario ? 'usuario' : 'asistente',
    'texto': texto,
  };
}

/// Datos del negocio que el asistente logró recopilar, si los hubo.
class DatosNegocio {
  /// Crea los datos de un negocio a registrar.
  const DatosNegocio({
    required this.nombre,
    required this.tipo,
    required this.direccion,
  });

  /// Nombre comercial del negocio.
  final String nombre;

  /// Giro o categoría del negocio.
  final String tipo;

  /// Dirección del negocio.
  final String direccion;
}

/// Resultado de una llamada al asistente, ya listo para la interfaz.
class ResultadoAsistente {
  /// Crea el resultado de una llamada al asistente.
  const ResultadoAsistente({
    required this.respuesta,
    this.datosNegocio,
    this.disponible = true,
    this.limiteAlcanzado = false,
  });

  /// Texto que se muestra en la burbuja del chat: la respuesta del modelo o un
  /// mensaje amigable para la persona.
  final String respuesta;

  /// Datos del negocio cuando el intent los recopiló; null en otro caso.
  final DatosNegocio? datosNegocio;

  /// false cuando el asistente no está disponible (sin URL configurada o 503).
  final bool disponible;

  /// true cuando el backend rechazó la petición por límite de velocidad (429).
  final bool limiteAlcanzado;
}

/// Un producto del carrito, sugerido por el asistente o ya confirmado.
class ItemPedido {
  /// Crea un ítem del pedido.
  const ItemPedido({
    required this.productoId,
    required this.nombre,
    required this.cantidad,
    required this.precioUnitario,
    required this.subtotal,
  });

  final String productoId;
  final String nombre;
  final int cantidad;
  final double precioUnitario;
  final double subtotal;

  factory ItemPedido.fromJson(Map<String, dynamic> json) => ItemPedido(
    productoId: json['productoId'] as String,
    nombre: json['nombre'] as String,
    cantidad: (json['cantidad'] as num).toInt(),
    precioUnitario: (json['precioUnitario'] as num).toDouble(),
    subtotal: (json['subtotal'] as num).toDouble(),
  );

  /// Forma mínima que espera el backend al reenviar el carrito actual.
  Map<String, dynamic> aCarritoJson() => {
    'productoId': productoId,
    'cantidad': cantidad,
  };
}

/// Resultado de un turno del chat de pedido de un negocio específico.
class ResultadoPedido {
  const ResultadoPedido({
    required this.respuesta,
    required this.itemsSugeridos,
    required this.totalEstimado,
  });

  /// Texto que se muestra en la burbuja del chat.
  final String respuesta;

  /// Carrito actualizado tras este turno (reemplaza al anterior, no se suma).
  final List<ItemPedido> itemsSugeridos;

  final double totalEstimado;
}

/// Cliente del asistente de Xoloy.
///
/// Ya no habla con Gemini directamente: llama al proxy de nuestro backend, que
/// es el único que guarda la clave. Las llamadas son HTTP sin estado, así que
/// no hay init ni warm-up.
class AsistenteService {
  AsistenteService._({String? baseUrl, http.Client Function()? crearCliente})
    : _baseUrlInyectada = baseUrl,
      _crearCliente = crearCliente;

  /// Instancia única del servicio.
  static final AsistenteService instance = AsistenteService._();

  /// Permite seguir usando `AsistenteService()` como antes.
  factory AsistenteService() => instance;

  /// Constructor solo para pruebas: fija la URL base y cómo se crea el cliente.
  @visibleForTesting
  factory AsistenteService.paraPruebas({
    required String baseUrl,
    required http.Client Function() crearCliente,
  }) => AsistenteService._(baseUrl: baseUrl, crearCliente: crearCliente);

  /// URL base inyectada en pruebas; null en producción (se usa [Env]).
  final String? _baseUrlInyectada;

  /// Fábrica de cliente HTTP inyectada en pruebas; null usa `http.Client()`.
  final http.Client Function()? _crearCliente;

  /// Texto cuando el asistente no está disponible en este entorno.
  static const String mensajeNoConfigurado =
      'El asistente no está disponible en este momento.';

  /// Texto cuando la persona escribe demasiado rápido (el backend respondió 429).
  static const String mensajeLimite =
      'Estás enviando mensajes muy rápido. Espera un momento y vuelve a intentar.';

  /// Texto cuando no se pudo conectar con el backend.
  static const String mensajeErrorRed =
      'No pude conectar con el asistente. Revisa tu conexión e inténtalo de nuevo.';

  /// Texto cuando el backend no entendió la solicitud (400).
  static const String mensajeSolicitudInvalida =
      'No pude entender tu mensaje. ¿Puedes escribirlo de otra forma?';

  /// Máximo de turnos que acepta el backend.
  static const int _maxMensajes = 20;

  /// Máximo de caracteres por turno que acepta el backend.
  static const int _maxTextoPorMensaje = 2000;

  /// Máximo de caracteres sumados que acepta el backend.
  static const int _maxTextoTotal = 8000;

  /// Tiempo máximo de espera por una respuesta del backend.
  static const Duration _timeout = Duration(seconds: 20);

  /// true si hay una URL del backend configurada (vía `--dart-define` o inyectada).
  bool get estaConfigurado => _baseUrl.isNotEmpty;

  /// Envía la conversación al backend y devuelve siempre un resultado mostrable.
  ///
  /// Nunca lanza excepciones ni expone detalles técnicos en [ResultadoAsistente.respuesta]:
  /// los fallos se traducen a [mensajeErrorRed], [mensajeLimite],
  /// [mensajeSolicitudInvalida] o [mensajeNoConfigurado].
  Future<ResultadoAsistente> responder({
    required IntentAsistente intent,
    required List<MensajeAsistente> mensajes,
  }) async {
    if (!estaConfigurado) {
      return const ResultadoAsistente(
        respuesta: mensajeNoConfigurado,
        disponible: false,
      );
    }

    final historial = _prepararHistorial(mensajes);
    if (historial.isEmpty) {
      return const ResultadoAsistente(respuesta: mensajeSolicitudInvalida);
    }

    final client = _crearCliente?.call() ?? http.Client();
    try {
      final response = await client
          .post(
            Uri.parse('$_baseUrl/api/asistente/chat'),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'intent': intent.valorApi,
              'mensajes': historial.map((mensaje) => mensaje.aJson()).toList(),
            }),
          )
          .timeout(_timeout);
      return _interpretarRespuesta(response);
    } on TimeoutException {
      _registrarFallo('timeout');
      return const ResultadoAsistente(respuesta: mensajeErrorRed);
    } on http.ClientException catch (error) {
      _registrarFallo('client-exception', error);
      return const ResultadoAsistente(respuesta: mensajeErrorRed);
    } catch (error) {
      // Red caída, DNS, TLS u otro fallo del cliente HTTP: no se filtra el
      // detalle a la persona, pero sí queda en el log para poder depurarlo.
      _registrarFallo('desconocido', error);
      return const ResultadoAsistente(respuesta: mensajeErrorRed);
    } finally {
      client.close();
    }
  }

  /// Un turno del chat de pedido de un negocio específico: el backend busca
  /// en SU catálogo lo que menciona [mensaje] y regresa el carrito
  /// actualizado (no acumulado: [carritoActual] se manda para que el
  /// backend pueda ajustarlo, pero la respuesta ya trae el carrito completo
  /// que reemplaza al anterior).
  ///
  /// null si el asistente no está configurado o la llamada falla; quien
  /// llama decide qué mostrar (a diferencia de [responder], que siempre
  /// mandan solo en un endpoint específico por negocio).
  Future<ResultadoPedido?> pedirEnNegocio({
    required String empresaId,
    required String mensaje,
    required List<ItemPedido> carritoActual,
  }) async {
    if (!estaConfigurado) return null;

    final client = _crearCliente?.call() ?? http.Client();
    try {
      final response = await client
          .post(
            Uri.parse('$_baseUrl/api/empresas/$empresaId/asistente'),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'mensaje': mensaje,
              'carrito': carritoActual
                  .map((item) => item.aCarritoJson())
                  .toList(),
            }),
          )
          .timeout(_timeout);

      if (response.statusCode != 200) {
        _registrarFallo('pedido-status-${response.statusCode}');
        return null;
      }

      final cuerpo = jsonDecode(utf8.decode(response.bodyBytes));
      if (cuerpo is! Map<String, dynamic>) {
        _registrarFallo('pedido-json-invalido');
        return null;
      }

      final respuesta = cuerpo['respuesta'];
      final itemsCrudos = cuerpo['itemsSugeridos'];
      final total = cuerpo['totalEstimado'];
      if (respuesta is! String || itemsCrudos is! List || total is! num) {
        _registrarFallo('pedido-forma-inesperada');
        return null;
      }

      return ResultadoPedido(
        respuesta: respuesta,
        itemsSugeridos: itemsCrudos
            .whereType<Map<String, dynamic>>()
            .map(ItemPedido.fromJson)
            .toList(),
        totalEstimado: total.toDouble(),
      );
    } catch (error) {
      _registrarFallo('pedido-desconocido', error);
      return null;
    } finally {
      client.close();
    }
  }

  /// Deja constancia del fallo sin exponerlo en la interfaz.
  void _registrarFallo(String motivo, [Object? error]) {
    debugPrint(
      'ASISTENTE_CLIENTE_ERROR motivo=$motivo base=${_baseUrl.isNotEmpty} '
      'error=${error ?? 'sin-detalle'}',
    );
  }

  /// URL base del backend sin slash final, para no duplicar la diagonal.
  String get _baseUrl {
    final base = (_baseUrlInyectada ?? Env.asistenteApiBaseUrl).trim();
    return base.endsWith('/') ? base.substring(0, base.length - 1) : base;
  }

  /// Traduce el código de estado HTTP a un resultado para la interfaz.
  ResultadoAsistente _interpretarRespuesta(http.Response response) {
    switch (response.statusCode) {
      case 200:
        final cuerpo = _decodificar(response);
        if (cuerpo == null) {
          return const ResultadoAsistente(respuesta: mensajeErrorRed);
        }
        final respuesta = cuerpo['respuesta'];
        if (respuesta is! String || respuesta.trim().isEmpty) {
          return const ResultadoAsistente(respuesta: mensajeErrorRed);
        }
        return ResultadoAsistente(
          respuesta: respuesta.trim(),
          datosNegocio: _leerDatosNegocio(cuerpo['datosNegocio']),
        );
      case 400:
        return const ResultadoAsistente(respuesta: mensajeSolicitudInvalida);
      case 429:
        return const ResultadoAsistente(
          respuesta: mensajeLimite,
          limiteAlcanzado: true,
        );
      case 503:
        return const ResultadoAsistente(
          respuesta: mensajeNoConfigurado,
          disponible: false,
        );
      default:
        // 502 (falla del proveedor) y cualquier otro estado no esperado.
        return const ResultadoAsistente(respuesta: mensajeErrorRed);
    }
  }

  /// Decodifica el JSON con UTF-8 explícito para no romper acentos.
  Map<String, dynamic>? _decodificar(http.Response response) {
    try {
      final decodificado = jsonDecode(utf8.decode(response.bodyBytes));
      return decodificado is Map<String, dynamic> ? decodificado : null;
    } catch (_) {
      return null;
    }
  }

  /// Lee `datosNegocio` solo si trae los tres textos no vacíos.
  DatosNegocio? _leerDatosNegocio(Object? valor) {
    if (valor is! Map) return null;
    final nombre = valor['nombre'];
    final tipo = valor['tipo'];
    final direccion = valor['direccion'];
    if (nombre is! String || nombre.trim().isEmpty) return null;
    if (tipo is! String || tipo.trim().isEmpty) return null;
    if (direccion is! String || direccion.trim().isEmpty) return null;
    return DatosNegocio(
      nombre: nombre.trim(),
      tipo: tipo.trim(),
      direccion: direccion.trim(),
    );
  }

  /// Ajusta la conversación a los límites del backend antes de enviarla.
  ///
  /// Descarta turnos vacíos, turnos de asistente al inicio o al final, deja los
  /// últimos 20 turnos, recorta cada texto a 2000 caracteres y tira los turnos
  /// más viejos hasta que la suma quede en 8000 caracteres o menos.
  List<MensajeAsistente> _prepararHistorial(List<MensajeAsistente> mensajes) {
    final recortados = <MensajeAsistente>[
      for (final mensaje in mensajes)
        if (mensaje.texto.trim().isNotEmpty)
          MensajeAsistente(
            texto: _truncar(mensaje.texto),
            deUsuario: mensaje.deUsuario,
          ),
    ];

    _quitarTurnosAsistenteExtremos(recortados);

    if (recortados.length > _maxMensajes) {
      recortados.removeRange(0, recortados.length - _maxMensajes);
    }

    var total = recortados.fold<int>(
      0,
      (suma, mensaje) => suma + mensaje.texto.length,
    );
    while (recortados.isNotEmpty && total > _maxTextoTotal) {
      total -= recortados.removeAt(0).texto.length;
    }

    // Al tirar los más viejos pudo quedar un turno de asistente al inicio.
    _quitarTurnosAsistenteExtremos(recortados);
    return recortados;
  }

  /// Quita turnos de asistente del inicio y del final de la lista.
  void _quitarTurnosAsistenteExtremos(List<MensajeAsistente> mensajes) {
    while (mensajes.isNotEmpty && !mensajes.first.deUsuario) {
      mensajes.removeAt(0);
    }
    while (mensajes.isNotEmpty && !mensajes.last.deUsuario) {
      mensajes.removeLast();
    }
  }

  /// Recorta el texto a 2000 unidades sin partir un par de surrogates (emoji).
  String _truncar(String texto) {
    if (texto.length <= _maxTextoPorMensaje) return texto;
    var corte = _maxTextoPorMensaje;
    final ultima = texto.codeUnitAt(corte - 1);
    if (ultima >= 0xD800 && ultima <= 0xDBFF) corte -= 1;
    return texto.substring(0, corte);
  }
}

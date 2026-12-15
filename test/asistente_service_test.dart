import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:xoloy/config/asistente_service.dart';

/// URL base ficticia: nunca apunta a un backend real.
const String _baseUrlPrueba = 'https://servidor.ejemplo-pruebas.test';

/// Respuesta HTTP con el cuerpo en JSON y UTF-8 explícito.
http.Response respuestaJson(Object cuerpo, int estado) => http.Response.bytes(
      utf8.encode(jsonEncode(cuerpo)),
      estado,
      headers: const {'content-type': 'application/json; charset=utf-8'},
    );

/// Servicio con URL base y cliente mock inyectados.
AsistenteService crearServicio(
  String baseUrl, {
  required Future<http.Response> Function(http.Request) manejador,
}) {
  final cliente = MockClient(manejador);
  return AsistenteService.paraPruebas(
    baseUrl: baseUrl,
    crearCliente: () => cliente,
  );
}

/// Cuerpo JSON que realmente se envió en [request].
Map<String, dynamic> cuerpoEnviado(http.Request request) =>
    jsonDecode(utf8.decode(request.bodyBytes)) as Map<String, dynamic>;

/// Turnos que realmente se enviaron en [request].
List<Map<String, dynamic>> mensajesEnviados(http.Request request) =>
    (cuerpoEnviado(request)['mensajes'] as List).cast<Map<String, dynamic>>();

/// Una conversación mínima válida (empieza y termina en turno de usuario).
const List<MensajeAsistente> _conversacionSimple = [
  MensajeAsistente(texto: 'Hola, ¿qué puedes hacer?', deUsuario: true),
];

/// Texto de exactamente [largo] caracteres.
String textoLargo(int largo) => List<String>.filled(largo, 'a').join();

/// Bloque de exactamente 2000 caracteres, distinguible por [indice].
String bloqueDeDosMil(int indice) => 'bloque $indice '.padRight(2000, 'a');

void main() {
  group('respuesta 200', () {
    test('con respuesta y datosNegocio completos: devuelve ambos recortados',
        () async {
      late http.Request enviado;
      final servicio = crearServicio(
        _baseUrlPrueba,
        manejador: (request) async {
          enviado = request;
          return respuestaJson({
            'respuesta': '  Listo, ya tengo los datos.  ',
            'datosNegocio': {
              'nombre': '  Panadería de Prueba  ',
              'tipo': '  Panadería  ',
              'direccion': '  Calle Ficticia 123  ',
            },
          }, 200);
        },
      );

      final resultado = await servicio.responder(
        intent: IntentAsistente.registroNegocio,
        mensajes: const [
          MensajeAsistente(texto: 'Quiero registrar mi negocio', deUsuario: true),
        ],
      );

      expect(enviado.url.host, 'servidor.ejemplo-pruebas.test');
      expect(resultado.respuesta, 'Listo, ya tengo los datos.');
      expect(resultado.disponible, isTrue);
      expect(resultado.limiteAlcanzado, isFalse);
      expect(resultado.datosNegocio, isNotNull);
      expect(resultado.datosNegocio!.nombre, 'Panadería de Prueba');
      expect(resultado.datosNegocio!.tipo, 'Panadería');
      expect(resultado.datosNegocio!.direccion, 'Calle Ficticia 123');
    });

    test('con datosNegocio incompleto: datosNegocio null y respuesta se conserva',
        () async {
      final servicio = crearServicio(
        _baseUrlPrueba,
        manejador: (_) async => respuestaJson({
          'respuesta': 'Me falta la dirección del negocio.',
          'datosNegocio': {
            'nombre': 'Panadería de Prueba',
            'tipo': 'Panadería',
          },
        }, 200),
      );

      final resultado = await servicio.responder(
        intent: IntentAsistente.registroNegocio,
        mensajes: _conversacionSimple,
      );

      expect(resultado.respuesta, 'Me falta la dirección del negocio.');
      expect(resultado.datosNegocio, isNull);
      expect(resultado.disponible, isTrue);
    });

    test('con respuesta vacía o solo espacios: cae en mensajeErrorRed', () async {
      for (final respuesta in const ['', '   ']) {
        final servicio = crearServicio(
          _baseUrlPrueba,
          manejador: (_) async => respuestaJson({'respuesta': respuesta}, 200),
        );

        final resultado = await servicio.responder(
          intent: IntentAsistente.chatGeneral,
          mensajes: _conversacionSimple,
        );

        expect(
          resultado.respuesta,
          AsistenteService.mensajeErrorRed,
          reason: 'Una respuesta en blanco ($respuesta) no sirve para la burbuja.',
        );
        expect(resultado.datosNegocio, isNull);
      }
    });

    test('con cuerpo que no es JSON: cae en mensajeErrorRed', () async {
      final servicio = crearServicio(
        _baseUrlPrueba,
        manejador: (_) async => http.Response.bytes(
          utf8.encode('esto no es json'),
          200,
        ),
      );

      final resultado = await servicio.responder(
        intent: IntentAsistente.chatGeneral,
        mensajes: _conversacionSimple,
      );

      expect(resultado.respuesta, AsistenteService.mensajeErrorRed);
      expect(resultado.datosNegocio, isNull);
    });

    test('con un arreglo JSON en vez de objeto: cae en mensajeErrorRed', () async {
      final servicio = crearServicio(
        _baseUrlPrueba,
        manejador: (_) async => respuestaJson(const ['respuesta', 'suelta'], 200),
      );

      final resultado = await servicio.responder(
        intent: IntentAsistente.chatGeneral,
        mensajes: _conversacionSimple,
      );

      expect(resultado.respuesta, AsistenteService.mensajeErrorRed);
    });
  });

  group('códigos de estado del backend', () {
    test('400: devuelve mensajeSolicitudInvalida', () async {
      final servicio = crearServicio(
        _baseUrlPrueba,
        manejador: (_) async => http.Response('', 400),
      );

      final resultado = await servicio.responder(
        intent: IntentAsistente.chatGeneral,
        mensajes: _conversacionSimple,
      );

      expect(resultado.respuesta, AsistenteService.mensajeSolicitudInvalida);
      expect(resultado.disponible, isTrue);
      expect(resultado.limiteAlcanzado, isFalse);
    });

    test('429: devuelve mensajeLimite y marca limiteAlcanzado', () async {
      final servicio = crearServicio(
        _baseUrlPrueba,
        manejador: (_) async => http.Response('', 429),
      );

      final resultado = await servicio.responder(
        intent: IntentAsistente.chatGeneral,
        mensajes: _conversacionSimple,
      );

      expect(resultado.respuesta, AsistenteService.mensajeLimite);
      expect(resultado.limiteAlcanzado, isTrue);
      expect(resultado.disponible, isTrue);
    });

    test('503: devuelve mensajeNoConfigurado y marca disponible=false', () async {
      final servicio = crearServicio(
        _baseUrlPrueba,
        manejador: (_) async => http.Response('', 503),
      );

      final resultado = await servicio.responder(
        intent: IntentAsistente.chatGeneral,
        mensajes: _conversacionSimple,
      );

      expect(resultado.respuesta, AsistenteService.mensajeNoConfigurado);
      expect(resultado.disponible, isFalse);
      expect(resultado.limiteAlcanzado, isFalse);
    });

    test('502: cae en mensajeErrorRed', () async {
      final servicio = crearServicio(
        _baseUrlPrueba,
        manejador: (_) async => http.Response('', 502),
      );

      final resultado = await servicio.responder(
        intent: IntentAsistente.chatGeneral,
        mensajes: _conversacionSimple,
      );

      expect(resultado.respuesta, AsistenteService.mensajeErrorRed);
      expect(resultado.disponible, isTrue);
      expect(resultado.limiteAlcanzado, isFalse);
    });
  });

  group('fallos de red y configuración', () {
    test('el cliente lanza ClientException: mensajeErrorRed sin lanzar', () async {
      final servicio = crearServicio(
        _baseUrlPrueba,
        manejador: (_) async => throw http.ClientException('sin red de prueba'),
      );

      final resultado = await servicio.responder(
        intent: IntentAsistente.chatGeneral,
        mensajes: _conversacionSimple,
      );

      expect(resultado.respuesta, AsistenteService.mensajeErrorRed);
      expect(resultado.disponible, isTrue);
      expect(resultado.datosNegocio, isNull);
    });

    test('URL base vacía: disponible=false, mensajeNoConfigurado y sin llamadas',
        () async {
      var llamadas = 0;
      final servicio = crearServicio(
        '',
        manejador: (_) async {
          llamadas++;
          return respuestaJson({'respuesta': 'no debería llegar aquí'}, 200);
        },
      );

      final resultado = await servicio.responder(
        intent: IntentAsistente.chatGeneral,
        mensajes: _conversacionSimple,
      );

      expect(servicio.estaConfigurado, isFalse);
      expect(resultado.respuesta, AsistenteService.mensajeNoConfigurado);
      expect(resultado.disponible, isFalse);
      expect(llamadas, 0, reason: 'Sin URL base no se debe tocar la red.');
    });
  });

  group('construcción de la petición', () {
    test('URL base con slash final: una sola diagonal antes de /api', () async {
      late http.Request enviado;
      final servicio = crearServicio(
        '$_baseUrlPrueba/',
        manejador: (request) async {
          enviado = request;
          return respuestaJson({'respuesta': 'ok'}, 200);
        },
      );

      await servicio.responder(
        intent: IntentAsistente.chatGeneral,
        mensajes: _conversacionSimple,
      );

      expect(enviado.url.path, '/api/asistente/chat');
      expect(enviado.url.toString(), '$_baseUrlPrueba/api/asistente/chat');
      expect(
        enviado.url.toString().contains('//api'),
        isFalse,
        reason: 'El slash final de la base no debe duplicarse.',
      );
    });

    test('intent chat_general y roles usuario/asistente tal como los espera la API',
        () async {
      late http.Request enviado;
      final servicio = crearServicio(
        _baseUrlPrueba,
        manejador: (request) async {
          enviado = request;
          return respuestaJson({'respuesta': 'ok'}, 200);
        },
      );

      await servicio.responder(
        intent: IntentAsistente.chatGeneral,
        mensajes: const [
          MensajeAsistente(texto: 'Hola', deUsuario: true),
          MensajeAsistente(texto: '¿En qué te ayudo?', deUsuario: false),
          MensajeAsistente(texto: 'Busco comida', deUsuario: true),
        ],
      );

      final cuerpo = cuerpoEnviado(enviado);
      expect(cuerpo['intent'], 'chat_general');
      expect(
        (cuerpo['mensajes'] as List).map((m) => (m as Map)['rol']).toList(),
        ['usuario', 'asistente', 'usuario'],
      );
      expect(mensajesEnviados(enviado).last['texto'], 'Busco comida');
    });

    test('intent registro_negocio tal como lo espera la API', () async {
      late http.Request enviado;
      final servicio = crearServicio(
        _baseUrlPrueba,
        manejador: (request) async {
          enviado = request;
          return respuestaJson({'respuesta': 'ok'}, 200);
        },
      );

      await servicio.responder(
        intent: IntentAsistente.registroNegocio,
        mensajes: _conversacionSimple,
      );

      expect(cuerpoEnviado(enviado)['intent'], 'registro_negocio');
    });
  });

  group('guardarraíles del historial enviado', () {
    test('25 turnos: se envían exactamente 20 y se tiran los más viejos', () async {
      late http.Request enviado;
      final servicio = crearServicio(
        _baseUrlPrueba,
        manejador: (request) async {
          enviado = request;
          return respuestaJson({'respuesta': 'ok'}, 200);
        },
      );

      await servicio.responder(
        intent: IntentAsistente.chatGeneral,
        mensajes: List.generate(
          25,
          (i) => MensajeAsistente(texto: 'turno $i', deUsuario: true),
        ),
      );

      final enviados = mensajesEnviados(enviado);
      expect(enviados, hasLength(20));
      expect(enviados.first['texto'], 'turno 5');
      expect(enviados.last['texto'], 'turno 24');
    });

    test('un mensaje de 3000 caracteres se recorta a 2000', () async {
      late http.Request enviado;
      final servicio = crearServicio(
        _baseUrlPrueba,
        manejador: (request) async {
          enviado = request;
          return respuestaJson({'respuesta': 'ok'}, 200);
        },
      );

      await servicio.responder(
        intent: IntentAsistente.chatGeneral,
        mensajes: [MensajeAsistente(texto: textoLargo(3000), deUsuario: true)],
      );

      final enviados = mensajesEnviados(enviado);
      expect(enviados, hasLength(1));
      expect((enviados.single['texto'] as String).length, 2000);
    });

    test('historial de más de 8000 caracteres: la suma enviada no pasa de 8000',
        () async {
      late http.Request enviado;
      final servicio = crearServicio(
        _baseUrlPrueba,
        manejador: (request) async {
          enviado = request;
          return respuestaJson({'respuesta': 'ok'}, 200);
        },
      );

      await servicio.responder(
        intent: IntentAsistente.chatGeneral,
        mensajes: List.generate(
          5,
          (i) => MensajeAsistente(texto: bloqueDeDosMil(i), deUsuario: true),
        ),
      );

      final enviados = mensajesEnviados(enviado);
      final total = enviados.fold<int>(
        0,
        (suma, mensaje) => suma + (mensaje['texto'] as String).length,
      );
      expect(total, lessThanOrEqualTo(8000));
      expect(enviados, hasLength(4));
      expect(enviados.first['texto'], bloqueDeDosMil(1));
      expect(enviados.last['texto'], bloqueDeDosMil(4));
    });

    test('historial que termina en turno del asistente: ese turno no se envía',
        () async {
      late http.Request enviado;
      final servicio = crearServicio(
        _baseUrlPrueba,
        manejador: (request) async {
          enviado = request;
          return respuestaJson({'respuesta': 'ok'}, 200);
        },
      );

      await servicio.responder(
        intent: IntentAsistente.chatGeneral,
        mensajes: const [
          MensajeAsistente(texto: 'Hola', deUsuario: true),
          MensajeAsistente(
            texto: 'turno de asistente sin responder',
            deUsuario: false,
          ),
        ],
      );

      final enviados = mensajesEnviados(enviado);
      expect(enviados, hasLength(1));
      expect(enviados.last['rol'], 'usuario');
      expect(
        enviados.map((m) => m['texto']),
        isNot(contains('turno de asistente sin responder')),
      );
    });

    test('acentos: el JSON enviado es UTF-8 correcto y la respuesta decodifica',
        () async {
      late http.Request enviado;
      final servicio = crearServicio(
        _baseUrlPrueba,
        manejador: (request) async {
          enviado = request;
          return respuestaJson({
            'respuesta': 'Sí, el maíz está en la sección de abarrotes.',
          }, 200);
        },
      );

      final resultado = await servicio.responder(
        intent: IntentAsistente.chatGeneral,
        mensajes: const [
          MensajeAsistente(texto: '¿Dónde está el maíz?', deUsuario: true),
        ],
      );

      // Se decodifica el cuerpo crudo para probar el UTF-8 sin atajos.
      final cuerpoCrudo = utf8.decode(enviado.bodyBytes);
      expect(cuerpoCrudo, contains('¿Dónde está el maíz?'));
      expect(resultado.respuesta, 'Sí, el maíz está en la sección de abarrotes.');
    });
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xoloy/screens/register_business/register_business_screen.dart';
import 'package:xoloy/screens/register_usuario/register_usuario_screen.dart';

import 'support/xoloy_test_harness.dart';

/// Smoke test de las pantallas de registro "viejas".
///
/// La lógica de guardado se extrajo a `RegistroUsuarioContenido` y
/// `RegistroNegocioContenido`, que ahora comparten el panel dividido de
/// `RegisterScreen`. Estos tests blindan que los marcos originales siguen
/// montando ese contenido y que no aparecen errores de layout al construirlos.
void main() {
  testWidgets(
    'RegisterUsuarioScreen: monta su contenido sin errores de layout',
    (tester) async {
      await fijarViewport(tester, const Size(1440, 900));
      final errores = await montarCapturandoErrores(
        tester,
        const ProviderScope(
          child: MaterialApp(home: RegisterUsuarioScreen()),
        ),
      );

      expect(
        errores,
        isEmpty,
        reason: 'RegisterUsuarioScreen debe construir sin errores de layout; '
            'se reportaron: $errores',
      );
      expect(
        find.text('Crea tu perfil'),
        findsOneWidget,
        reason: 'El encabezado original debe seguir pintándose.',
      );
      expect(
        find.text('Nombre o apodo'),
        findsOneWidget,
        reason: 'El formulario de usuario (RegistroUsuarioContenido) debe '
            'estar montado dentro del marco.',
      );
      expect(
        find.text('Guardar y empezar'),
        findsOneWidget,
        reason: 'El botón de guardar del formulario de usuario debe estar '
            'montado.',
      );
    },
  );

  testWidgets(
    'RegisterBusinessScreen: monta su contenido sin errores de layout '
    '(Geolocator solo se usa al tocar "Usar mi ubicación")',
    (tester) async {
      // Geolocator NO se invoca al construir: queda dentro de
      // `_getLocationAddress`, que solo corre al tocar el ícono de ubicación.
      // Por eso la pantalla se puede montar en test sin permisos ni canal de
      // plataforma; probar el guardado real sí requeriría mocks.
      await fijarViewport(tester, const Size(1440, 900));
      final errores = await montarCapturandoErrores(
        tester,
        const ProviderScope(
          child: MaterialApp(home: RegisterBusinessScreen()),
        ),
      );

      expect(
        errores,
        isEmpty,
        reason: 'RegisterBusinessScreen debe construir sin errores de layout; '
            'se reportaron: $errores',
      );
      expect(
        find.text('Registra tu negocio'),
        findsOneWidget,
        reason: 'El encabezado original de negocio debe seguir pintándose.',
      );
      expect(
        find.text('Nombre del negocio'),
        findsOneWidget,
        reason: 'El formulario de negocio (RegistroNegocioContenido) debe '
            'estar montado dentro del marco.',
      );
      expect(
        find.text('¿Normalmente tienes reservas y adelantos?'),
        findsOneWidget,
        reason: 'La pregunta de reservas debe estar montada.',
      );
      expect(
        find.text('Entrar a mi tienda'),
        findsOneWidget,
        reason: 'La barra de acciones con el botón principal debe estar '
            'montada.',
      );
      expect(
        find.text('Probar la Tienda Demo'),
        findsOneWidget,
        reason: 'La entrada demo debe seguir disponible en el marco viejo.',
      );
      expect(
        find.text('Dirección (opcional)'),
        findsOneWidget,
        reason: 'El campo de dirección debe estar montado.',
      );
    },
  );
}

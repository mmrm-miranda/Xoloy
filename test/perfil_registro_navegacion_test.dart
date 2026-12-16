import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xoloy/core/providers/modo_provider.dart';
import 'package:xoloy/core/providers/perfil_provider.dart';
import 'package:xoloy/core/providers/tienda_fija_provider.dart';
import 'package:xoloy/core/router/app_router.dart';
import 'package:xoloy/screens/perfil/perfil_screen.dart';
import 'package:xoloy/screens/register/register_screen.dart';
import 'package:xoloy/screens/register/widgets/panel_ilustracion.dart';
import 'package:xoloy/screens/register/widgets/panel_tienda_fija.dart';

import 'support/tienda_fija_fake.dart';
import 'support/xoloy_test_harness.dart';

/// Perfil sin cuenta: el botón de registro debe abrir SIEMPRE el panel
/// dividido (`AppRoutes.registro`), con el modo inicial que corresponde.
///
/// Antes navegaba a las pantallas viejas (`/registro-usuario` y
/// `/registro-negocio`); ahora la ruta recibe el modo del usuario por
/// `arguments` y `RegisterScreen` arranca con el switch en ese estado:
/// visitante → apagado, tienda → encendido.
void main() {
  /// Último `pushNamed` que se le pidió al Navigator, registrado antes de
  /// delegar en `generateRoute`. Se mira aquí porque los helpers `_slide` y
  /// `_fade` del router no reenvían `settings` a la ruta creada: el nombre no
  /// se puede leer después desde `ModalRoute.settings`.
  String? rutaPedida;
  Object? argumentosPedidos;

  /// Interruptor de modo. No se busca con `find.byType(Switch)` a secas:
  /// hay otros switches en pantalla (letra grande, reservas). Se busca por
  /// el `Semantics` que lo etiqueta.
  Finder switchModoTienda() => find.descendant(
        of: find.byWidgetPredicate(
          (widget) =>
              widget is Semantics &&
              widget.properties.label == 'Registrarme como tienda',
        ),
        matching: find.byType(Switch),
      );

  Future<void> montarPerfil(
    WidgetTester tester, {
    required bool enModoTienda,
    Size viewport = const Size(1440, 900),
  }) async {
    await fijarViewport(tester, viewport);
    rutaPedida = null;
    argumentosPedidos = null;

    // Perfil vacío sin tocar SharedPreferences: los providers de perfil se
    // sobreescriben con notifiers que no cargan nada, porque en el entorno de
    // test ese canal no responde (ver `xoloy_header_right_align_test.dart`).
    // La tienda fija también se sustituye por un fake: en modo tienda,
    // RegisterScreen monta PanelTiendaFija, que consulta el repo al
    // construirse y Supabase no está inicializado en tests.
    final container = ProviderContainer(
      overrides: [
        perfilUsuarioProvider.overrideWith(_PerfilVacio.new),
        perfilNegocioProvider.overrideWith(_PerfilNegocioVacio.new),
        tiendaFijaRepositoryProvider.overrideWithValue(const TiendaFijaFake()),
      ],
    );
    addTearDown(container.dispose);
    if (enModoTienda) {
      container.read(modoTiendaProvider.notifier).setTienda();
    }

    final errores = await montarCapturandoErrores(
      tester,
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          onGenerateRoute: (settings) {
            rutaPedida = settings.name;
            argumentosPedidos = settings.arguments;
            return generateRoute(settings);
          },
          home: const PerfilScreen(),
        ),
      ),
    );
    expect(
      errores,
      isEmpty,
      reason: 'PerfilScreen debe montar sin errores de layout; se '
          'reportaron: $errores',
    );
  }

  testWidgets(
    'modo visitante: "Crear mi cuenta" abre /registro con el switch apagado',
    (tester) async {
      await montarPerfil(tester, enModoTienda: false);

      final boton = find.widgetWithText(ElevatedButton, 'Crear mi cuenta');
      await tester.ensureVisible(boton);
      await tester.pumpAndSettle();
      await tester.tap(boton);
      await tester.pumpAndSettle();

      expect(
        find.byType(RegisterScreen),
        findsOneWidget,
        reason: 'El botón debe abrir el panel dividido RegisterScreen.',
      );
      expect(
        rutaPedida,
        AppRoutes.registro,
        reason: 'Debe navegar por AppRoutes.registro, no por las rutas '
            'viejas /registro-usuario ni /registro-negocio.',
      );
      expect(
        argumentosPedidos,
        isFalse,
        reason: 'La ruta debe recibir `arguments: false` para abrir el '
            'registro en modo usuario.',
      );
      expect(
        tester.widget<Switch>(switchModoTienda()).value,
        isFalse,
        reason: 'Desde el modo visitante el interruptor debe arrancar '
            'apagado (modo usuario).',
      );
      expect(
        find.text('Crea tu perfil'),
        findsOneWidget,
        reason: 'El encabezado debe hablar del usuario.',
      );
      expect(
        find.text('Nombre o apodo'),
        findsOneWidget,
        reason: 'Debe montarse el formulario de usuario.',
      );
    },
  );

  testWidgets(
    'modo tienda: "Registrar mi negocio" abre /registro con el switch encendido',
    (tester) async {
      await montarPerfil(tester, enModoTienda: true);

      final boton = find.widgetWithText(ElevatedButton, 'Registrar mi negocio');
      await tester.ensureVisible(boton);
      await tester.pumpAndSettle();
      await tester.tap(boton);
      await tester.pumpAndSettle();

      expect(
        find.byType(RegisterScreen),
        findsOneWidget,
        reason: 'El botón debe abrir el panel dividido RegisterScreen.',
      );
      expect(
        rutaPedida,
        AppRoutes.registro,
        reason: 'En modo tienda también se navega a AppRoutes.registro.',
      );
      expect(
        argumentosPedidos,
        isTrue,
        reason: 'La ruta debe recibir `arguments: true` para abrir el '
            'registro con el switch de tienda encendido.',
      );
      expect(
        tester.widget<Switch>(switchModoTienda()).value,
        isTrue,
        reason: 'Desde el modo tienda el interruptor debe arrancar encendido.',
      );
      expect(
        find.text('Registra tu negocio'),
        findsOneWidget,
        reason: 'El encabezado debe hablar del negocio.',
      );
      expect(
        find.byType(PanelTiendaFija),
        findsOneWidget,
        reason: 'En modo tienda debe montarse el panel de la tienda fija, no '
            'un formulario de negocio.',
      );
      expect(
        find.text(tiendaFijaDeEjemplo.nombre),
        findsOneWidget,
        reason: 'El panel debe mostrar la tienda del repositorio (el fake en '
            'tests).',
      );
      expect(
        find.widgetWithText(ElevatedButton, 'Entrar a mi tienda'),
        findsOneWidget,
        reason: 'El botón principal del panel de tienda debe estar montado.',
      );
      expect(
        find.text('Nombre del negocio'),
        findsNothing,
        reason: 'El formulario de negocio ya no existe en RegisterScreen.',
      );
      expect(
        find.text('Nombre o apodo'),
        findsNothing,
        reason: 'El formulario de usuario no debe convivir con el modo tienda.',
      );
    },
  );

  testWidgets(
    'modo visitante: el panel muestra principal_u.png y el botón de registro',
    (tester) async {
      await montarPerfil(tester, enModoTienda: false);

      expect(
        find.image(const AssetImage('assets/principal_u.png')),
        findsOneWidget,
        reason: 'En Modo Usuario el panel dividido debe mostrar el alebrije '
            'del usuario.',
      );
      expect(
        find.widgetWithText(ElevatedButton, 'Crear mi cuenta'),
        findsOneWidget,
        reason: 'El estado vacío sigue ofreciendo crear la cuenta.',
      );
    },
  );

  testWidgets(
    'modo tienda: el panel muestra almacen_t.png',
    (tester) async {
      await montarPerfil(tester, enModoTienda: true);

      expect(
        find.image(const AssetImage('assets/almacen_t.png')),
        findsOneWidget,
        reason: 'En Modo Tienda el panel dividido debe mostrar el kawaii del '
            'almacén, igual que en el registro.',
      );
      expect(
        find.widgetWithText(ElevatedButton, 'Registrar mi negocio'),
        findsOneWidget,
        reason: 'El estado vacío sigue ofreciendo registrar el negocio.',
      );
    },
  );

  testWidgets(
    'pantalla angosta (<720): el panel va arriba en compacto y no hay '
    'desbordes de layout',
    (tester) async {
      // `montarPerfil` falla si Flutter reporta algún RenderFlex overflow:
      // en angosto el panel debe apilarse en modo compacto y el contenido
      // desplazarse debajo, igual que en LoginScreen.
      await montarPerfil(
        tester,
        enModoTienda: false,
        viewport: const Size(400, 800),
      );

      expect(
        find.byType(PanelIlustracion),
        findsOneWidget,
        reason: 'El panel dividido también se muestra en pantalla angosta.',
      );
      expect(
        find.image(const AssetImage('assets/principal_u.png')),
        findsOneWidget,
        reason: 'La ilustración del modo usuario sigue presente arriba.',
      );
      expect(
        find.widgetWithText(ElevatedButton, 'Crear mi cuenta'),
        findsOneWidget,
        reason: 'El botón de registro sigue disponible debajo del panel.',
      );
    },
  );
}

/// Perfil de usuario vacío: evita la carga desde SharedPreferences.
class _PerfilVacio extends PerfilUsuarioNotifier {
  @override
  PerfilUsuario? build() => null;
}

/// Perfil de negocio vacío: misma razón que [_PerfilVacio].
class _PerfilNegocioVacio extends PerfilNegocioNotifier {
  @override
  PerfilNegocio? build() => null;
}

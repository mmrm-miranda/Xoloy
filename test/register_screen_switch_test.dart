import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xoloy/core/providers/tienda_fija_provider.dart';
import 'package:xoloy/screens/register/register_screen.dart';
import 'package:xoloy/screens/register/widgets/panel_ilustracion.dart';
import 'package:xoloy/screens/register/widgets/panel_tienda_fija.dart';

import 'support/tienda_fija_fake.dart';
import 'support/xoloy_test_harness.dart';

/// Regresión del switch "Registrarme como tienda" del panel dividido.
///
/// Un solo interruptor debe cambiar DOS cosas a la vez en la misma pantalla,
/// sin navegar: la ilustración del panel izquierdo (`principal_u.png` ↔
/// `almacen_t.png`) y el contenido derecho (formulario de usuario ↔ panel de
/// la tienda fija [PanelTiendaFija], que registra directo con "Café Xolo"
/// sin formulario). Si alguna de las dos se queda atrás, o si la pantalla
/// llega a navegar al cambiar de modo, estos tests fallan.
void main() {
  /// Interruptor de modo. No se puede buscar con `find.byType(Switch)` a
  /// secas: en modo usuario hay OTRO switch en pantalla, el de "Letra
  /// grande". Se busca por el `Semantics` que lo etiqueta.
  Finder switchModoTienda() => find.descendant(
        of: find.byWidgetPredicate(
          (widget) =>
              widget is Semantics &&
              widget.properties.label == 'Registrarme como tienda',
        ),
        matching: find.byType(Switch),
      );

  /// Asset que el panel de ilustración está pintando ahora.
  String assetIlustracion(WidgetTester tester) {
    final imagen = tester.widget<Image>(
      find.descendant(
        of: find.byType(PanelIlustracion),
        matching: find.byType(Image),
      ),
    );
    return (imagen.image as AssetImage).assetName;
  }

  Future<void> montar(WidgetTester tester, {TiendaFijaRepository? repo}) async {
    await fijarViewport(tester, const Size(1440, 900));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tiendaFijaRepositoryProvider
              .overrideWithValue(repo ?? const TiendaFijaFake()),
        ],
        child: const MaterialApp(home: RegisterScreen()),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'arranca en modo usuario: switch apagado, principal_u.png y formulario de usuario',
    (tester) async {
      await montar(tester);

      expect(
        switchModoTienda(),
        findsOneWidget,
        reason: 'La tarjeta "Registrarme como tienda" debe estar en pantalla '
            'desde el inicio.',
      );
      expect(
        tester.widget<Switch>(switchModoTienda()).value,
        isFalse,
        reason: 'Al abrir el registro el interruptor debe arrancar apagado '
            '(modo usuario).',
      );
      expect(
        assetIlustracion(tester),
        'assets/principal_u.png',
        reason: 'En modo usuario el panel izquierdo muestra la ilustración '
            'del usuario (principal_u.png).',
      );
      expect(
        find.text('Crea tu perfil'),
        findsOneWidget,
        reason: 'El encabezado debe hablar al usuario, no al negocio.',
      );
      expect(
        find.text('Nombre o apodo'),
        findsOneWidget,
        reason: 'El formulario de usuario (campo de nombre) debe estar montado.',
      );
      expect(
        find.text('Guardar y empezar'),
        findsOneWidget,
        reason: 'El botón de guardar del formulario de usuario debe estar '
            'montado.',
      );
      expect(
        find.text('Nombre del negocio'),
        findsNothing,
        reason: 'El formulario de negocio NO debe estar montado en modo '
            'usuario: los dos formularios no conviven.',
      );
      expect(
        find.text('Probar la Tienda Demo'),
        findsNothing,
        reason: 'La barra de acciones de negocio (demo) no debe verse en modo '
            'usuario.',
      );
      expect(
        find.text('Entrar a mi tienda'),
        findsNothing,
        reason: 'El botón de entrar a la tienda no debe verse en modo usuario.',
      );
      expect(
        find.byType(PanelTiendaFija),
        findsNothing,
        reason: 'El panel de la tienda fija no debe estar montado en modo '
            'usuario.',
      );
    },
  );

  testWidgets(
    'activar el switch cambia la ilustración a almacen_t.png y muestra el '
    'panel de la tienda fija (sin navegar)',
    (tester) async {
      await montar(tester);

      await tester.tap(switchModoTienda());
      await tester.pumpAndSettle();

      expect(
        tester.widget<Switch>(switchModoTienda()).value,
        isTrue,
        reason: 'Al tocar el interruptor debe quedar encendido (modo tienda).',
      );
      expect(
        assetIlustracion(tester),
        'assets/almacen_t.png',
        reason: 'Encender el switch debe cambiar la ilustración del panel a la '
            'de tienda (almacen_t.png).',
      );
      expect(
        find.text('Registra tu negocio'),
        findsOneWidget,
        reason: 'El encabezado debe cambiar al hablar del negocio.',
      );
      expect(
        find.byType(PanelTiendaFija),
        findsOneWidget,
        reason: 'Con el switch encendido debe montarse el panel de la tienda '
            'fija en lugar del formulario de usuario.',
      );
      expect(
        find.text(tiendaFijaDeEjemplo.nombre),
        findsOneWidget,
        reason: 'El panel debe mostrar la tienda que devolvió el repositorio '
            '(en tests, la del fake).',
      );
      expect(
        find.text(tiendaFijaDeEjemplo.categoria),
        findsOneWidget,
        reason: 'El panel también pinta la categoría de la tienda del repo.',
      );
      expect(
        find.widgetWithText(ElevatedButton, 'Entrar a mi tienda'),
        findsOneWidget,
        reason: 'El botón principal del panel debe estar montado en modo '
            'tienda.',
      );
      expect(
        find.text('Nombre del negocio'),
        findsNothing,
        reason: 'El formulario de negocio ya no existe en esta pantalla: el '
            'modo tienda usa el panel fijo.',
      );
      expect(
        find.text('¿Normalmente tienes reservas y adelantos?'),
        findsNothing,
        reason: 'La pregunta de reservas era del formulario de negocio, que '
            'ya no se monta en RegisterScreen.',
      );
      expect(
        find.text('Probar la Tienda Demo'),
        findsNothing,
        reason: 'La barra de acciones de negocio (demo) tampoco pertenece al '
            'panel de la tienda fija.',
      );
      expect(
        find.text('Nombre o apodo'),
        findsNothing,
        reason: 'Al entrar en modo tienda el formulario de usuario debe '
            'desmontarse (no conviven los dos).',
      );
      expect(
        find.text('Guardar y empezar'),
        findsNothing,
        reason: 'El botón de guardar de usuario no debe quedar detrás del '
            'panel de tienda.',
      );
      expect(
        find.text('Crea tu perfil'),
        findsNothing,
        reason: 'El encabezado de usuario debe haberse reemplazado.',
      );

      // Sigue en la misma pantalla: no hubo navegación al cambiar de modo.
      expect(
        find.byType(RegisterScreen),
        findsOneWidget,
        reason: 'Cambiar de modo no debe navegar: debe seguir montada la '
            'misma RegisterScreen.',
      );
    },
  );

  testWidgets(
    'en modo tienda, si el repo falla el panel muestra el aviso de error '
    '(no crashea)',
    (tester) async {
      await montar(tester, repo: const TiendaFijaQueFalla());

      await tester.tap(switchModoTienda());
      await tester.pumpAndSettle();

      expect(
        find.byType(PanelTiendaFija),
        findsOneWidget,
        reason: 'Aunque la consulta falle, el panel debe seguir montado.',
      );
      expect(
        find.text(mensajeErrorTiendaFija),
        findsOneWidget,
        reason: 'Con el repo en error el panel debe mostrar su aviso, no '
            'explotar.',
      );
      expect(
        find.widgetWithText(ElevatedButton, 'Entrar a mi tienda'),
        findsOneWidget,
        reason: 'El botón sigue disponible para reintentar la consulta.',
      );
      expect(
        find.byType(RegisterScreen),
        findsOneWidget,
        reason: 'El error no debe provocar navegación ni desmontar la '
            'pantalla.',
      );
    },
  );

  testWidgets(
    'apagar el switch regresa al formulario de usuario y a principal_u.png',
    (tester) async {
      await montar(tester);

      // Encender…
      await tester.tap(switchModoTienda());
      await tester.pumpAndSettle();
      expect(
        assetIlustracion(tester),
        'assets/almacen_t.png',
        reason: 'Precondición: con el switch encendido se ve la ilustración '
            'de tienda.',
      );

      // …y volver a apagar.
      await tester.tap(switchModoTienda());
      await tester.pumpAndSettle();

      expect(
        find.byType(AlertDialog),
        findsNothing,
        reason: 'El lado de tienda no tiene datos que perder: al volver a '
            'usuario no debe pedirse confirmación.',
      );
      expect(
        tester.widget<Switch>(switchModoTienda()).value,
        isFalse,
        reason: 'El interruptor debe volver a quedar apagado.',
      );
      expect(
        assetIlustracion(tester),
        'assets/principal_u.png',
        reason: 'Al apagar el switch la ilustración debe volver a la del '
            'usuario (principal_u.png).',
      );
      expect(
        find.text('Nombre o apodo'),
        findsOneWidget,
        reason: 'El formulario de usuario debe volver a montarse.',
      );
      expect(
        find.text('Guardar y empezar'),
        findsOneWidget,
        reason: 'El botón de guardar de usuario debe volver a montarse.',
      );
      expect(
        find.text('Crea tu perfil'),
        findsOneWidget,
        reason: 'El encabezado debe volver a hablar del usuario.',
      );
      expect(
        find.byType(PanelTiendaFija),
        findsNothing,
        reason: 'El panel de la tienda fija debe desmontarse al apagar el '
            'switch.',
      );
      expect(
        find.text('Probar la Tienda Demo'),
        findsNothing,
        reason: 'La barra de acciones de negocio debe desaparecer al apagar.',
      );
      expect(
        find.byType(RegisterScreen),
        findsOneWidget,
        reason: 'También al volver atrás se debe quedar en la misma pantalla.',
      );
    },
  );

  testWidgets(
    'formulario de usuario: nombre vacío muestra el error y no navega',
    (tester) async {
      await montar(tester);

      final guardar = find.widgetWithText(ElevatedButton, 'Guardar y empezar');
      await tester.ensureVisible(guardar);
      await tester.pumpAndSettle();
      await tester.tap(guardar);
      await tester.pump();
      // El SnackBar tarda ~250ms en entrar.
      await tester.pump(const Duration(milliseconds: 400));

      expect(
        find.text('Pon tu nombre o apodo para continuar'),
        findsOneWidget,
        reason: 'Con el nombre vacío debe mostrarse el mensaje de validación '
            'en un SnackBar.',
      );
      expect(
        find.text('Listo, ya tienes tu perfil en Xoloy'),
        findsNothing,
        reason: 'Sin nombre no debe completarse el guardado.',
      );
      expect(
        find.byType(RegisterScreen),
        findsOneWidget,
        reason: 'La validación no debe navegar: hay que seguir en el '
            'registro.',
      );
    },
  );
}

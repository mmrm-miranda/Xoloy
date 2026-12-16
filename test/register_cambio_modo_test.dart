import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xoloy/core/providers/tienda_fija_provider.dart';
import 'package:xoloy/screens/register/register_screen.dart';
import 'package:xoloy/screens/register/widgets/panel_tienda_fija.dart';

import 'support/tienda_fija_fake.dart';
import 'support/xoloy_test_harness.dart';

/// Aviso al cambiar de modo con datos escritos en el formulario de usuario.
///
/// El interruptor "Registrarme como tienda" reemplaza el formulario de
/// usuario por el panel de la tienda fija dentro de la misma pantalla. Solo
/// el formulario de usuario puede tener datos que se perderían: si el
/// usuario ya escribió algo, cambiar de modo pide confirmación ("Cancelar"
/// no cambia, "Continuar" cambia y descarta). El lado de tienda no monta
/// formulario (el panel fijo no recibe datos), así que desde ahí el cambio
/// nunca pregunta; con el formulario vacío el cambio también es directo.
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

  /// Botón dentro del diálogo de confirmación de cambio de modo.
  Finder botonDeDialogo(String texto) => find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(TextButton, texto),
      );

  Future<void> montar(WidgetTester tester) async {
    await fijarViewport(tester, const Size(1440, 900));
    // El lado de tienda consulta la tienda fija al montarse: se sustituye el
    // repo por un fake para no depender de Supabase en este test.
    final errores = await montarCapturandoErrores(
      tester,
      ProviderScope(
        overrides: [
          tiendaFijaRepositoryProvider
              .overrideWithValue(const TiendaFijaFake()),
        ],
        child: const MaterialApp(home: RegisterScreen()),
      ),
    );
    expect(
      errores,
      isEmpty,
      reason: 'RegisterScreen debe montar sin errores de layout; se '
          'reportaron: $errores',
    );
  }

  testWidgets(
    'con el nombre escrito, activar el switch pide confirmación antes de '
    'borrar',
    (tester) async {
      await montar(tester);

      final campoNombre = find.byType(TextField).first;
      await tester.ensureVisible(campoNombre);
      await tester.pumpAndSettle();
      await tester.enterText(campoNombre, 'Lupita');

      await tester.tap(switchModoTienda());
      await tester.pumpAndSettle();

      expect(
        find.byType(AlertDialog),
        findsOneWidget,
        reason: 'Con algo escrito debe aparecer el diálogo de confirmación.',
      );
      expect(
        find.text('Cambiar de modo borrará lo que escribiste.'),
        findsOneWidget,
        reason: 'El diálogo debe avisar que el contenido se borraría.',
      );
      expect(
        botonDeDialogo('Cancelar'),
        findsOneWidget,
        reason: 'Debe existir una salida que no cambie de modo.',
      );
      expect(
        botonDeDialogo('Continuar'),
        findsOneWidget,
        reason: 'Debe existir la opción que confirma el cambio.',
      );

      // Cancelar: no cambia de modo y lo escrito sigue intacto.
      await tester.tap(botonDeDialogo('Cancelar'));
      await tester.pumpAndSettle();

      expect(
        find.byType(AlertDialog),
        findsNothing,
        reason: 'Al cancelar el diálogo debe cerrarse.',
      );
      expect(
        tester.widget<Switch>(switchModoTienda()).value,
        isFalse,
        reason: 'Al cancelar el interruptor debe seguir apagado.',
      );
      expect(
        find.byType(PanelTiendaFija),
        findsNothing,
        reason: 'Al cancelar no debe montarse el panel de la tienda fija: se '
            'sigue en el formulario de usuario.',
      );
      expect(
        find.text('Lupita'),
        findsOneWidget,
        reason: 'Al cancelar no se debe descartar lo escrito.',
      );

      // Continuar: cambia de modo y descarta lo escrito.
      await tester.tap(switchModoTienda());
      await tester.pumpAndSettle();
      await tester.tap(botonDeDialogo('Continuar'));
      await tester.pumpAndSettle();

      expect(
        tester.widget<Switch>(switchModoTienda()).value,
        isTrue,
        reason: 'Al confirmar el interruptor debe quedar encendido.',
      );
      expect(
        find.byType(PanelTiendaFija),
        findsOneWidget,
        reason: 'Al confirmar debe montarse el panel de la tienda fija.',
      );
      expect(
        find.widgetWithText(ElevatedButton, 'Entrar a mi tienda'),
        findsOneWidget,
        reason: 'El botón principal del panel de tienda debe estar montado.',
      );
      expect(
        find.text('Nombre o apodo'),
        findsNothing,
        reason: 'Al confirmar el formulario de usuario debe desmontarse.',
      );
    },
  );

  // Nota: el test "con el negocio escrito, desactivar el switch también
  // pide confirmación" se eliminó junto con el cambio de requisito: la
  // pantalla de registro ya no monta formulario de negocio en modo tienda
  // (hoy es PanelTiendaFija, sin datos de entrada), así que no existe nada
  // escrito del lado tienda que pudiera perderse al volver a usuario.

  testWidgets(
    'con el formulario vacío, cambiar de modo no muestra ningún diálogo '
    '(ni al encender ni al volver)',
    (tester) async {
      await montar(tester);

      // Usuario vacío → tienda: cambio directo.
      await tester.tap(switchModoTienda());
      await tester.pumpAndSettle();

      expect(
        find.byType(AlertDialog),
        findsNothing,
        reason: 'Sin datos escritos el cambio debe ser directo.',
      );
      expect(
        tester.widget<Switch>(switchModoTienda()).value,
        isTrue,
        reason: 'El interruptor debe quedar encendido sin pasar por diálogo.',
      );
      expect(
        find.byType(PanelTiendaFija),
        findsOneWidget,
        reason: 'El panel de la tienda fija debe montarse directo.',
      );

      // Tienda → usuario: el lado de tienda no tiene datos que perder,
      // así que la vuelta tampoco puede mostrar diálogo.
      await tester.tap(switchModoTienda());
      await tester.pumpAndSettle();

      expect(
        find.byType(AlertDialog),
        findsNothing,
        reason: 'Desde la tienda fija nunca hay datos que confirmar: el '
            'cambio de vuelta debe ser directo.',
      );
      expect(
        tester.widget<Switch>(switchModoTienda()).value,
        isFalse,
        reason: 'El interruptor debe volver a quedar apagado.',
      );
      expect(
        find.text('Nombre o apodo'),
        findsOneWidget,
        reason: 'Debe volver el formulario de usuario.',
      );
      expect(
        find.byType(PanelTiendaFija),
        findsNothing,
        reason: 'El panel de la tienda fija debe desmontarse.',
      );
    },
  );
}

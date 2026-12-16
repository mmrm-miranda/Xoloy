import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xoloy/screens/register/register_screen.dart';

import 'support/xoloy_test_harness.dart';

/// Aviso al cambiar de modo con datos escritos en el formulario.
///
/// El interruptor "Registrarme como tienda" reemplaza un formulario por el
/// otro dentro de la misma pantalla. Si el usuario ya escribió algo, cambiar
/// de modo lo borraría: por eso aparece un diálogo con "Cancelar" (no cambia)
/// y "Continuar" (cambia y descarta). Con el formulario vacío el cambio es
/// directo, sin preguntar.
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
    final errores = await montarCapturandoErrores(
      tester,
      const ProviderScope(child: MaterialApp(home: RegisterScreen())),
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
        find.text('Nombre del negocio'),
        findsNothing,
        reason: 'Al cancelar se debe seguir en el formulario de usuario.',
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
        find.text('Nombre del negocio'),
        findsOneWidget,
        reason: 'Al confirmar debe montarse el formulario de negocio.',
      );
      expect(
        find.text('Nombre o apodo'),
        findsNothing,
        reason: 'Al confirmar el formulario de usuario debe desmontarse.',
      );
    },
  );

  testWidgets(
    'con el negocio escrito, desactivar el switch también pide confirmación',
    (tester) async {
      await montar(tester);

      // Formulario vacío: el primer cambio debe ser directo, sin diálogo.
      await tester.tap(switchModoTienda());
      await tester.pumpAndSettle();
      expect(
        find.byType(AlertDialog),
        findsNothing,
        reason: 'Con el formulario vacío no debe preguntar nada.',
      );

      // El primer campo del formulario de negocio es "Nombre del negocio".
      final campoNombre = find.byType(TextField).first;
      await tester.ensureVisible(campoNombre);
      await tester.pumpAndSettle();
      await tester.enterText(campoNombre, 'Tortillería La Güera');

      await tester.tap(switchModoTienda());
      await tester.pumpAndSettle();

      expect(
        find.text('Cambiar de modo borrará lo que escribiste.'),
        findsOneWidget,
        reason: 'Apagar el switch con el negocio escrito también debe avisar.',
      );

      await tester.tap(botonDeDialogo('Continuar'));
      await tester.pumpAndSettle();

      expect(
        tester.widget<Switch>(switchModoTienda()).value,
        isFalse,
        reason: 'Al confirmar el interruptor debe volver a quedar apagado.',
      );
      expect(
        find.text('Nombre o apodo'),
        findsOneWidget,
        reason: 'Al confirmar debe volver el formulario de usuario.',
      );
      expect(
        find.text('Nombre del negocio'),
        findsNothing,
        reason: 'Al confirmar el formulario de negocio debe desmontarse.',
      );
    },
  );

  testWidgets(
    'con el formulario vacío, cambiar de modo no muestra ningún diálogo',
    (tester) async {
      await montar(tester);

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
        find.text('Nombre del negocio'),
        findsOneWidget,
        reason: 'El formulario de negocio debe montarse directo.',
      );
    },
  );
}

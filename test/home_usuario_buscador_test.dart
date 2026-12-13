import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xoloy/core/theme/xoloy_theme.dart';
import 'package:xoloy/core/widgets/xoloy_lugar_card.dart';
import 'package:xoloy/screens/home_usuario/home_usuario_screen.dart';

import 'support/xoloy_test_harness.dart';

/// Regresión del buscador real de `HomeUsuarioScreen`.
///
/// Verifica el filtrado por título/descripción, el estado vacío, el botón de
/// limpiar y la normalización de tildes/mayúsculas. El campo se localiza por su
/// `Key('buscadorCategorias')` y el botón por `Key('limpiarBusqueda')`.
void main() {
  Future<void> montarBuscador(WidgetTester tester) async {
    await fijarViewport(tester, const Size(1920, 1080));
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: XoloyTheme.light,
          home: const HomeUsuarioScreen(),
        ),
      ),
    );
    await tester.pump();
  }

  Future<void> escribir(WidgetTester tester, String texto) async {
    await tester.enterText(
      find.byKey(const Key('buscadorCategorias')),
      texto,
    );
    await tester.pump();
  }

  testWidgets(
    'buscador: un texto que coincide deja la tarjeta esperada y filtra el resto',
    (tester) async {
      await montarBuscador(tester);
      await escribir(tester, 'comida');

      expect(
        find.byType(XoloyLugarCard),
        findsOneWidget,
        reason: 'Solo "Comida y antojos" contiene "comida"; debe quedar 1 tarjeta.',
      );
      expect(
        find.text('COMIDA Y ANTOJOS'),
        findsOneWidget,
        reason: 'La tarjeta de comida debe seguir visible con su título en '
            'mayúsculas.',
      );
    },
  );

  testWidgets(
    'buscador: sin coincidencias muestra el estado vacío y quita las 3 tarjetas',
    (tester) async {
      await montarBuscador(tester);
      await escribir(tester, 'zzzz');

      expect(
        find.byType(XoloyLugarCard),
        findsNothing,
        reason: 'Sin coincidencias no debe quedar ninguna tarjeta.',
      );
      expect(
        find.text('Sin resultados para «zzzz»'),
        findsOneWidget,
        reason: 'Debe mostrarse el estado vacío con el texto buscado entre comillas.',
      );
    },
  );

  testWidgets(
    'buscador: el botón limpiar vacía el texto visible, restaura las 3 y quita el sufijo',
    (tester) async {
      await montarBuscador(tester);
      await escribir(tester, 'zzzz');

      expect(
        find.byKey(const Key('limpiarBusqueda')),
        findsOneWidget,
        reason: 'Con texto en el campo debe aparecer el botón de limpiar.',
      );

      await tester.tap(find.byKey(const Key('limpiarBusqueda')));
      await tester.pump();

      // Medimos el texto que de verdad ve el usuario: el controller del
      // `EditableText` que pinta el TextField. Si alguien vuelve a quitar el
      // `controller` de `_Buscador`, el texto seguirá aquí y este aserto
      // fallará (no mira una variable interna, sino el campo renderizado).
      final textoVisible = tester
          .widget<EditableText>(
            find.descendant(
              of: find.byKey(const Key('buscadorCategorias')),
              matching: find.byType(EditableText),
            ),
          )
          .controller
          .text;
      expect(
        textoVisible,
        isEmpty,
        reason: 'Tras pulsar limpiar, el texto visible del campo debe quedar '
            'vacío; se leyó "$textoVisible" del controller real del campo.',
      );

      // Sin texto, el sufijo de limpiar ya no tiene razón de existir.
      expect(
        find.byKey(const Key('limpiarBusqueda')),
        findsNothing,
        reason: 'Con el campo vacío el sufijo de limpiar debe desaparecer.',
      );

      expect(
        find.byType(XoloyLugarCard),
        findsNWidgets(3),
        reason: 'Al limpiar la búsqueda deben volver las 3 categorías.',
      );
      expect(
        find.textContaining('Sin resultados'),
        findsNothing,
        reason: 'El estado vacío debe desaparecer al limpiar.',
      );
    },
  );

  testWidgets(
    'buscador: ignora tildes y mayúsculas ("ARTESANIAS" encuentra "Artesanías")',
    (tester) async {
      await montarBuscador(tester);
      await escribir(tester, 'ARTESANIAS');

      expect(
        find.byType(XoloyLugarCard),
        findsOneWidget,
        reason: '"artesanias" (sin tilde y en mayúsculas) debe encontrar la '
            'categoría cuya descripción dice "Artesanías".',
      );
      expect(
        find.text('COMPRAS Y TIENDAS'),
        findsOneWidget,
        reason: 'La coincidencia es "Compras y tiendas" por su descripción.',
      );
    },
  );
}

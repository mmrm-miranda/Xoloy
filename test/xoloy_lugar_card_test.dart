import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xoloy/core/theme/xoloy_theme.dart';
import 'package:xoloy/core/widgets/xoloy_lugar_card.dart';

import 'support/xoloy_test_harness.dart';

/// Regresión de `XoloyLugarCard` (tarjeta expandible).
///
/// Se monta aislada dentro de un `MaterialApp` con `XoloyTheme.light` y un
/// `SizedBox` de alto/ancho acotado, como exige el widget. Se cubren la
/// expansión por tap, hover y foco de teclado, el título en mayúsculas, el
/// botón de acción (invocación y ausencia cuando no hay `onAbrir`) y el
/// contrato de accesibilidad (button + estado expandido).
void main() {
  Widget tarjeta({VoidCallback? onAbrir}) => MaterialApp(
        theme: XoloyTheme.light,
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 320,
              height: 480,
              child: XoloyLugarCard(
                titulo: 'Comida y antojos',
                descripcion: 'Restaurantes, antojitos y postres.',
                imagen: 'assets/gastronomia_u.png',
                puntos: const [
                  '0% comisión con CoDi',
                  'Pide al instante',
                ],
                etiquetaAccion: 'Ver menú',
                onAbrir: onAbrir,
                topeIlustracion: 140,
              ),
            ),
          ),
        ),
      );

  Future<void> montar(WidgetTester tester, {VoidCallback? onAbrir}) async {
    await fijarViewport(tester, const Size(420, 800));
    await tester.pumpWidget(tarjeta(onAbrir: onAbrir));
    await tester.pump();
  }

  Future<void> alternar(WidgetTester tester) async {
    await tester.tap(find.byType(XoloyLugarCard));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets(
    'tarjeta: el tap revela los puntos y el botón; el segundo tap los oculta',
    (tester) async {
      await montar(tester, onAbrir: () {});

      // Colapsada: no se ven los puntos ni la acción.
      expect(
        find.text('0% comisión con CoDi'),
        findsNothing,
        reason: 'Colapsada la tarjeta no debe mostrar los puntos.',
      );
      expect(
        find.text('Ver menú'),
        findsNothing,
        reason: 'Colapsada la tarjeta no debe mostrar el botón de acción.',
      );

      // Primer tap: se expande.
      await alternar(tester);
      expect(
        find.text('0% comisión con CoDi'),
        findsOneWidget,
        reason: 'Al expandir deben aparecer los puntos pasados en `puntos`.',
      );
      expect(
        find.text('Pide al instante'),
        findsOneWidget,
        reason: 'Todos los puntos deben revelarse, no solo el primero.',
      );
      expect(
        find.text('Ver menú'),
        findsOneWidget,
        reason: 'Con `onAbrir` no nulo debe aparecer el botón de acción.',
      );

      // Segundo tap: se vuelve a ocultar.
      await alternar(tester);
      expect(
        find.text('0% comisión con CoDi'),
        findsNothing,
        reason: 'El segundo tap debe ocultar de nuevo los puntos.',
      );
      expect(
        find.text('Ver menú'),
        findsNothing,
        reason: 'El segundo tap debe ocultar también el botón de acción.',
      );
    },
  );

  testWidgets(
    'tarjeta: el hover del mouse la abre y al salir la vuelve a cerrar',
    (tester) async {
      await montar(tester, onAbrir: () {});

      // Puntero de mouse real: entra al centro de la tarjeta.
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      addTearDown(mouse.removePointer);
      await tester.pump();

      await mouse.moveTo(tester.getCenter(find.byType(XoloyLugarCard)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(
        find.text('0% comisión con CoDi'),
        findsOneWidget,
        reason: 'El hover (MouseRegion.onEnter) debe revelar los puntos.',
      );

      // Sale de la tarjeta: onExit debe ocultarlos.
      await mouse.moveTo(Offset.zero);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(
        find.text('0% comisión con CoDi'),
        findsNothing,
        reason: 'Al salir con el mouse (onExit) la tarjeta debe cerrarse.',
      );
    },
  );

  testWidgets(
    'tarjeta: el foco de teclado (Tab) la abre',
    (tester) async {
      await montar(tester, onAbrir: () {});

      // Tab mueve el foco al único control enfocable (el InkWell de la
      // tarjeta); su onFocusChange abre la tarjeta.
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(
        find.text('0% comisión con CoDi'),
        findsOneWidget,
        reason: 'Al enfocar con teclado (Tab) la tarjeta debe revelar los puntos.',
      );

      // Enter sobre la tarjeta enfocada la activa (ActivateIntent del
      // InkWell) sin cerrarla.
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(
        find.text('0% comisión con CoDi'),
        findsOneWidget,
        reason: 'Enter sobre la tarjeta enfocada debe mantenerla abierta.',
      );
      expect(
        find.text('Ver menú'),
        findsOneWidget,
        reason: 'Con foco/activación el botón de acción debe seguir visible.',
      );
    },
  );

  testWidgets(
    'tarjeta: el botón de acción invoca onAbrir',
    (tester) async {
      var abierto = false;
      await montar(tester, onAbrir: () => abierto = true);

      await alternar(tester);
      await tester.tap(find.text('Ver menú'));
      await tester.pump();

      expect(
        abierto,
        isTrue,
        reason: 'Pulsar el botón de acción debe invocar el callback `onAbrir`.',
      );
    },
  );

  testWidgets(
    'tarjeta: sin onAbrir no aparece el botón de acción',
    (tester) async {
      await montar(tester, onAbrir: null);

      await alternar(tester);

      // La tarjeta sí se abre (muestra puntos) pero no ofrece acción.
      expect(
        find.text('0% comisión con CoDi'),
        findsOneWidget,
        reason: 'La tarjeta se expande igual aunque no haya `onAbrir`.',
      );
      expect(
        find.text('Ver menú'),
        findsNothing,
        reason: 'Sin `onAbrir` no debe pintarse el texto del botón.',
      );
      expect(
        find.byType(ElevatedButton),
        findsNothing,
        reason: 'Sin `onAbrir` no debe existir el botón de acción.',
      );
    },
  );

  testWidgets(
    'tarjeta: el título se pinta tal cual (sin mayúsculas forzadas)',
    (tester) async {
      await montar(tester, onAbrir: () {});

      expect(
        find.text('Comida y antojos'),
        findsOneWidget,
        reason: 'El título debe renderizarse tal cual lo recibe la tarjeta.',
      );
      expect(
        find.text('COMIDA Y ANTOJOS'),
        findsNothing,
        reason: 'La tarjeta ya no fuerza mayúsculas en el título.',
      );
    },
  );

  testWidgets(
    'tarjeta: Semantics expone button y el estado expandido',
    (tester) async {
      final handle = tester.ensureSemantics();
      try {
        await montar(tester, onAbrir: () {});

        // El nodo con el contrato de accesibilidad es el `Semantics` de la
        // tarjeta (button + estado expandido), no el contenedor de la ruta.
        final semanticaTarjeta = find.byWidgetPredicate(
          (w) =>
              w is Semantics &&
              w.properties.button == true &&
              w.properties.expanded != null,
        );

        expect(
          tester.getSemantics(semanticaTarjeta),
          isSemantics(
            isButton: true,
            hasExpandedState: true,
            isExpanded: false,
          ),
          reason: 'Colapsada debe anunciarse como botón con isExpanded=false.',
        );

        await alternar(tester);

        expect(
          tester.getSemantics(semanticaTarjeta),
          isSemantics(
            isButton: true,
            hasExpandedState: true,
            isExpanded: true,
          ),
          reason: 'Abierta debe anunciarse con isExpanded=true.',
        );
      } finally {
        handle.dispose();
      }
    },
  );
}

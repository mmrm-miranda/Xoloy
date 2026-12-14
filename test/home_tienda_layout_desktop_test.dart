import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xoloy/core/theme/xoloy_theme.dart';
import 'package:xoloy/core/widgets/xoloy_footer.dart';
import 'package:xoloy/screens/home_tienda/home_tienda_screen.dart';

import 'support/xoloy_test_harness.dart';

/// Regresión del rediseño de Modo Tienda en escritorio.
///
/// `HomeTiendaScreen` no se abre desde la app en tests (la app arranca en
/// Usuario), así que se monta directamente. Se blindan desbordes, altura del
/// footer y ausencia de scroll en los tres viewports objetivo, y además se
/// recorren las cinco secciones operativas (Almacén, Entregas, Adelantos,
/// Agenda, Ventas) para confirmar que cada una se pinta sin desbordes.
void main() {
  const viewports = <Size>[
    Size(1920, 1080),
    Size(1440, 900),
    Size(1366, 768),
  ];

  for (final size in viewports) {
    final etiqueta = '${size.width.toInt()}x${size.height.toInt()}';

    testWidgets(
      'HomeTienda en escritorio $etiqueta: sin desbordes, footer ~150 y sin scroll',
      (tester) async {
        await fijarViewport(tester, size);

        final errores = await montarCapturandoErrores(
          tester,
          ProviderScope(
            child: MaterialApp(
              theme: XoloyTheme.light,
              home: const HomeTiendaScreen(),
            ),
          ),
        );

        // 1. Ningún error de layout (RenderFlex overflow incluido).
        expect(
          errores,
          isEmpty,
          reason: 'En $etiqueta la pantalla de Tienda reportó errores de '
              'desborde/constraints: ${errores.take(3).join(" | ")}',
        );

        // 2. El resumen del día se pinta.
        expect(
          find.text('Ventas hoy'),
          findsOneWidget,
          reason: 'El resumen del día debe verse en $etiqueta.',
        );

        // 3. Las cinco píldoras de sección están presentes y Almacén (la
        // sección inicial) muestra su tabla con la ganancia ya calculada.
        for (final etiquetaSeccion in [
          'Almacén',
          'Entregas',
          'Adelantos',
          'Agenda',
          'Ventas',
        ]) {
          expect(
            find.text(etiquetaSeccion),
            findsOneWidget,
            reason: 'La píldora "$etiquetaSeccion" debe verse en $etiqueta.',
          );
        }
        expect(
          find.text('Café de olla 1 kg'),
          findsOneWidget,
          reason: 'Almacén (sección inicial) debe listar sus productos en '
              '$etiqueta.',
        );
        expect(
          find.text(r'$55.00'),
          findsOneWidget,
          reason: 'La ganancia unitaria calculada del café de olla '
              '(\$140.00 - \$85.00) debe verse en $etiqueta.',
        );

        // 4. Cambiar a cada sección pinta su contenido propio, sin
        // desbordes nuevos.
        Future<void> irA(String etiquetaSeccion, Finder marcador) async {
          await tester.tap(find.text(etiquetaSeccion));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));
          expect(
            errores,
            isEmpty,
            reason: 'Cambiar a "$etiquetaSeccion" desbordó en $etiqueta: '
                '${errores.take(3).join(" | ")}',
          );
          expect(
            marcador,
            findsOneWidget,
            reason: 'La sección "$etiquetaSeccion" debe pintar su contenido '
                'en $etiqueta.',
          );
        }

        await irA('Entregas', find.text('Rosa Elena Pérez'));
        await irA('Adelantos', find.text('USR-1042'));
        await irA('Agenda', find.text('Mañana'));
        await irA('Ventas', find.text('V-00231'));

        // 5. Footer presente con altura compacta.
        expect(
          find.byType(XoloyFooter),
          findsOneWidget,
          reason: 'El footer compacto debe estar presente en $etiqueta.',
        );
        final footer = tester.getRect(find.byType(XoloyFooter));
        expect(
          footer.height,
          inInclusiveRange(120, 200),
          reason: 'El footer mide ${footer.height}px en $etiqueta; debe rondar '
              '150px y no volver a los 276+ del bug histórico.',
        );
        expect(
          (size.height - footer.bottom).abs(),
          lessThan(2),
          reason: 'El footer debe terminar al fondo de la pantalla en $etiqueta '
              '(bottom=${footer.bottom}, alto=${size.height}).',
        );

        // 6. Sin scroll en escritorio.
        final scroll = posicionVertical(tester);
        expect(
          scroll.maxScrollExtent,
          lessThan(1.0),
          reason: 'En $etiqueta la pantalla de Tienda no debe requerir scroll; '
              'maxScrollExtent=${scroll.maxScrollExtent}.',
        );
      },
    );
  }
}

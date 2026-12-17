import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xoloy/core/theme/xoloy_theme.dart';
import 'package:xoloy/core/widgets/xoloy_sidebar.dart';
import 'package:xoloy/screens/home_tienda/home_tienda_screen.dart';

import 'support/xoloy_test_harness.dart';

/// Regresión del rediseño de Modo Tienda en escritorio.
///
/// `HomeTiendaScreen` no se abre desde la app en tests (la app arranca en
/// Usuario), así que se monta directamente. Se blindan desbordes y ausencia
/// de scroll en los tres viewports objetivo, y además se recorren las cinco
/// secciones operativas (Almacén, Entregas, Adelantos, Agenda, Ventas) para
/// confirmar que cada una se pinta sin desbordes. Desde que el
/// header/footer horizontales pasaron a [XoloySidebar] en escritorio
/// (≥1100px), estos tres viewports —todos por encima del corte— deben
/// mostrar el sidebar a todo el alto en vez del footer horizontal.
void main() {
  const viewports = <Size>[Size(1920, 1080), Size(1440, 900), Size(1366, 768)];

  for (final size in viewports) {
    final etiqueta = '${size.width.toInt()}x${size.height.toInt()}';

    testWidgets(
      'HomeTienda en escritorio $etiqueta: sin desbordes, sidebar a todo el alto y sin scroll',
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
          reason:
              'En $etiqueta la pantalla de Tienda reportó errores de '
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
        // Almacén (sección inicial) ahora lee del negocio real elegido en
        // empresaActivaProvider; sin ninguno elegido (este test monta la
        // pantalla directo, sin pasar por el selector) muestra el aviso en
        // vez de productos.
        expect(
          find.textContaining('Elige un negocio'),
          findsOneWidget,
          reason:
              'Almacén debe avisar que falta elegir un negocio en '
              '$etiqueta.',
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
            reason:
                'Cambiar a "$etiquetaSeccion" desbordó en $etiqueta: '
                '${errores.take(3).join(" | ")}',
          );
          expect(
            marcador,
            findsOneWidget,
            reason:
                'La sección "$etiquetaSeccion" debe pintar su contenido '
                'en $etiqueta.',
          );
        }

        await irA('Entregas', find.text('Rosa Elena Pérez'));
        await irA('Adelantos', find.text('USR-1042'));
        await irA('Agenda', find.text('Mañana'));
        // Ventas ahora lee pedidos reales del negocio elegido en
        // empresaActivaProvider; sin ninguno elegido muestra el aviso.
        await irA('Ventas', find.textContaining('Elige un negocio'));

        // 5. Sidebar vertical presente, a todo el alto, en vez del footer
        // horizontal (que a este ancho ya no aplica).
        expect(
          find.byType(XoloySidebar),
          findsOneWidget,
          reason:
              'El sidebar vertical debe estar presente en $etiqueta '
              '(≥1100px ya no usa header/footer horizontales).',
        );
        final sidebar = tester.getRect(find.byType(XoloySidebar));
        expect(
          sidebar.width,
          XoloySidebar.ancho,
          reason: 'El sidebar debe conservar su ancho fijo en $etiqueta.',
        );
        expect(
          sidebar.height,
          size.height,
          reason:
              'El sidebar debe ocupar todo el alto de la pantalla en '
              '$etiqueta (alto=${sidebar.height}, pantalla=${size.height}).',
        );

        // 6. Sin scroll en escritorio.
        final scroll = posicionVertical(tester);
        expect(
          scroll.maxScrollExtent,
          lessThan(1.0),
          reason:
              'En $etiqueta la pantalla de Tienda no debe requerir scroll; '
              'maxScrollExtent=${scroll.maxScrollExtent}.',
        );
      },
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xoloy/core/theme/xoloy_theme.dart';
import 'package:xoloy/core/widgets/xoloy_lugar_card.dart';
import 'package:xoloy/core/widgets/xoloy_sidebar.dart';
import 'package:xoloy/screens/home_usuario/home_usuario_screen.dart';

import 'support/xoloy_test_harness.dart';

/// Regresión del rediseño de Modo Usuario en escritorio.
///
/// Blinda lo que se rompió al rediseñar: desbordes de layout y que la
/// pantalla arrastrara scroll en monitores donde debe caber completa. Desde
/// que el header/footer horizontales pasaron a [XoloySidebar] en escritorio
/// (≥1100px), estos tres viewports —todos por encima del corte— deben
/// mostrar el sidebar a todo el alto en vez del footer horizontal.
void main() {
  const viewports = <Size>[
    Size(1920, 1080),
    Size(1440, 900),
    Size(1366, 768),
  ];

  for (final size in viewports) {
    final etiqueta = '${size.width.toInt()}x${size.height.toInt()}';

    testWidgets(
      'HomeUsuario en escritorio $etiqueta: sin desbordes, sidebar a todo el alto y sin scroll',
      (tester) async {
        await fijarViewport(tester, size);

        final errores = await montarCapturandoErrores(
          tester,
          ProviderScope(
            child: MaterialApp(
              theme: XoloyTheme.light,
              home: const HomeUsuarioScreen(),
            ),
          ),
        );

        // 1. Ningún error de layout (RenderFlex overflow incluido).
        expect(
          errores,
          isEmpty,
          reason: 'En $etiqueta el layout reportó errores de desborde/constraints: '
              '${errores.take(3).join(" | ")}',
        );

        // 2. El sidebar vertical está presente y ocupa todo el alto de la
        // pantalla (no el footer horizontal, que a este ancho ya no aplica).
        expect(
          find.byType(XoloySidebar),
          findsOneWidget,
          reason: 'El sidebar vertical debe estar presente en $etiqueta '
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
          reason: 'El sidebar debe ocupar todo el alto de la pantalla en '
              '$etiqueta (alto=${sidebar.height}, pantalla=${size.height}).',
        );

        // 3. El cuerpo cabe sin scroll en escritorio.
        final scroll = posicionVertical(tester);
        expect(
          scroll.maxScrollExtent,
          lessThan(1.0),
          reason: 'En $etiqueta la pantalla no debe requerir scroll; '
              'maxScrollExtent=${scroll.maxScrollExtent}.',
        );

        // 4. Las 3 categorías siguen renderizadas.
        expect(
          find.byType(XoloyLugarCard),
          findsNWidgets(3),
          reason: 'Las 3 categorías deben verse sin scroll en $etiqueta.',
        );
      },
    );
  }
}

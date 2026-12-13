import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xoloy/core/providers/accesibilidad_provider.dart';
import 'package:xoloy/core/theme/xoloy_theme.dart';
import 'package:xoloy/screens/home_tienda/home_tienda_screen.dart';
import 'package:xoloy/screens/home_usuario/home_usuario_screen.dart';

import 'support/xoloy_test_harness.dart';

/// Regresión de "letra grande" en escritorio.
///
/// Los tramos de altura de ambas pantallas se calibraron a escala 1.0 y usan
/// `SliverFillRemaining(hasScrollBody: false)`: con 1.3x el contenido crece y,
/// si no cabe, Flutter desborda en vez de desplazar. Se activa el provider
/// antes de montar y se exige que no haya ningún error de layout.
void main() {
  const viewports = <Size>[
    Size(1920, 1080),
    Size(1440, 900),
    Size(1366, 768),
  ];

  for (final size in viewports) {
    final etiqueta = '${size.width.toInt()}x${size.height.toInt()}';

    testWidgets(
      'letra grande: HomeUsuario sin overflow en $etiqueta',
      (tester) async {
        await fijarViewport(tester, size);

        final container = ProviderContainer();
        addTearDown(container.dispose);
        container.read(letraGrandeProvider.notifier).toggle();

        final errores = await montarCapturandoErrores(
          tester,
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: XoloyTheme.light,
              home: const HomeUsuarioScreen(),
            ),
          ),
        );

        expect(
          errores,
          isEmpty,
          reason: 'Con letra grande (1.3x) en $etiqueta la pantalla de Usuario '
              'desbordó: ${errores.take(3).join(" | ")}',
        );
        // El tooltip cambia a "Vista normal" solo si el provider está activo:
        // confirma que el test realmente se ejecuta a 1.3x y no a 1.0.
        expect(
          find.byTooltip('Vista normal'),
          findsOneWidget,
          reason: 'La escala de letra grande debe estar activa en $etiqueta.',
        );
        expect(
          find.text('Comercios de tu zona'),
          findsOneWidget,
          reason: 'El cuerpo debe seguir renderizado con letra grande.',
        );
      },
    );

    testWidgets(
      'letra grande: HomeTienda sin overflow en $etiqueta',
      (tester) async {
        await fijarViewport(tester, size);

        final container = ProviderContainer();
        addTearDown(container.dispose);
        container.read(letraGrandeProvider.notifier).toggle();

        final errores = await montarCapturandoErrores(
          tester,
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: XoloyTheme.light,
              home: const HomeTiendaScreen(),
            ),
          ),
        );

        expect(
          errores,
          isEmpty,
          reason: 'Con letra grande (1.3x) en $etiqueta la pantalla de Tienda '
              'desbordó: ${errores.take(3).join(" | ")}',
        );
        expect(
          find.byTooltip('Vista normal'),
          findsOneWidget,
          reason: 'La escala de letra grande debe estar activa en $etiqueta.',
        );
        expect(
          find.text('Ventas hoy'),
          findsOneWidget,
          reason: 'El resumen debe seguir renderizado con letra grande.',
        );
      },
    );
  }
}

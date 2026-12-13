import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xoloy/core/theme/xoloy_theme.dart';
import 'package:xoloy/core/widgets/xoloy_footer.dart';
import 'package:xoloy/screens/home_tienda/home_tienda_screen.dart';
import 'package:xoloy/screens/home_usuario/home_usuario_screen.dart';

import 'support/xoloy_test_harness.dart';

/// Regresión de anchos intermedios (720–1100 px).
///
/// En ese rango la pantalla ya pone las tarjetas/módulos en fila, pero el
/// ancho no es de escritorio. Se comprueba que no haya overflow y que el
/// footer no se dispare de alto (el bug histórico lo llevaba a 276+ px).
void main() {
  const viewports = <Size>[
    Size(900, 1000),
    Size(1000, 800),
  ];

  for (final size in viewports) {
    final etiqueta = '${size.width.toInt()}x${size.height.toInt()}';

    for (final pantalla in <String>['usuario', 'tienda']) {
      testWidgets(
        'ancho intermedio: $pantalla $etiqueta sin overflow y footer acotado',
        (tester) async {
          await fijarViewport(tester, size);

          final errores = await montarCapturandoErrores(
            tester,
            ProviderScope(
              child: MaterialApp(
                theme: XoloyTheme.light,
                home: pantalla == 'usuario'
                    ? const HomeUsuarioScreen()
                    : const HomeTiendaScreen(),
              ),
            ),
          );

          expect(
            errores,
            isEmpty,
            reason: 'En $etiqueta (ancho intermedio) la pantalla de $pantalla '
                'desbordó: ${errores.take(3).join(" | ")}',
          );

          expect(
            find.byType(XoloyFooter),
            findsOneWidget,
            reason: 'El footer debe estar presente en $etiqueta.',
          );
          final footer = tester.getSize(find.byType(XoloyFooter));
          expect(
            footer.height,
            lessThan(260),
            reason: 'El footer mide ${footer.height}px en $etiqueta; no debe '
                'dispararse hacia el bug histórico de 276+ px.',
          );

          expect(
            find.text(
              pantalla == 'usuario' ? 'Comercios de tu zona' : 'Ventas hoy',
            ),
            findsOneWidget,
            reason: 'El cuerpo de $pantalla debe seguir renderizado en $etiqueta.',
          );
        },
      );
    }
  }
}

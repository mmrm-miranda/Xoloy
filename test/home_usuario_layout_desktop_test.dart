import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xoloy/core/theme/xoloy_theme.dart';
import 'package:xoloy/core/widgets/xoloy_footer.dart';
import 'package:xoloy/core/widgets/xoloy_lugar_card.dart';
import 'package:xoloy/screens/home_usuario/home_usuario_screen.dart';

import 'support/xoloy_test_harness.dart';

/// Regresión del rediseño de Modo Usuario en escritorio.
///
/// Blinda las tres cosas que se rompieron al rediseñar: desbordes de layout,
/// un footer que volvía a crecer (bug histórico de 276+px) y que la pantalla
/// arrastrara scroll en monitores donde debe caber completa.
void main() {
  const viewports = <Size>[
    Size(1920, 1080),
    Size(1440, 900),
    Size(1366, 768),
  ];

  for (final size in viewports) {
    final etiqueta = '${size.width.toInt()}x${size.height.toInt()}';

    testWidgets(
      'HomeUsuario en escritorio $etiqueta: sin desbordes, footer ~150 y sin scroll',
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

        // 2. El footer existe y conserva su altura compacta (~150, nunca 276+).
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
              '150px y no volver a los 276+ del bug histórico de anchos infinitos.',
        );

        // 3. El footer queda pegado al fondo: confirma que el cuerpo no lo
        // empuja fuera del viewport.
        expect(
          (size.height - footer.bottom).abs(),
          lessThan(2),
          reason: 'El footer debe terminar al fondo de la pantalla en $etiqueta '
              '(bottom=${footer.bottom}, alto=${size.height}).',
        );

        // 4. El cuerpo cabe sin scroll en escritorio.
        final scroll = posicionVertical(tester);
        expect(
          scroll.maxScrollExtent,
          lessThan(1.0),
          reason: 'En $etiqueta la pantalla no debe requerir scroll; '
              'maxScrollExtent=${scroll.maxScrollExtent}.',
        );

        // 5. Las 3 categorías siguen renderizadas.
        expect(
          find.byType(XoloyLugarCard),
          findsNWidgets(3),
          reason: 'Las 3 categorías deben verse sin scroll en $etiqueta.',
        );
      },
    );
  }
}

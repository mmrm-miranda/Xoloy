import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xoloy/core/providers/auth_provider.dart';
import 'package:xoloy/core/providers/modo_provider.dart';
import 'package:xoloy/core/theme/xoloy_theme.dart';
import 'package:xoloy/core/widgets/xoloy_avatar.dart';
import 'package:xoloy/core/widgets/xoloy_header.dart';

import 'support/xoloy_test_harness.dart';

/// Regresión de la alineación derecha del `XoloyHeader`.
///
/// Este es el test que blinda el bug histórico: en 1920px el avatar y el
/// control de letra quedaban cerca del centro dejando ~790px de barra vacía a
/// la derecha. Se mide el rect real del avatar contra el borde del viewport.
void main() {
  Future<void> montarHeader(
    WidgetTester tester, {
    String? subtitulo,
    Size size = const Size(1920, 1080),
  }) async {
    await fijarViewport(tester, size);
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: XoloyTheme.light,
          home: Scaffold(
            body: XoloyHeader(onPerfilTap: () {}, subtitulo: subtitulo),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  const viewports = <Size>[
    Size(1920, 1080),
    Size(1440, 900),
    Size(1366, 768),
  ];

  for (final size in viewports) {
    final etiqueta = '${size.width.toInt()}x${size.height.toInt()}';

    testWidgets(
      'XoloyHeader en $etiqueta: avatar y control de letra pegados a la derecha',
      (tester) async {
        await fijarViewport(tester, size);
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              theme: XoloyTheme.light,
              home: Scaffold(
                body: XoloyHeader(onPerfilTap: () {}),
              ),
            ),
          ),
        );
        await tester.pump();

        final avatar = tester.getRect(find.byType(XoloyAvatar));
        final letra = tester.getRect(find.byTooltip('Letra grande'));

        // En pantallas anchas el header usa 32px de padding derecho; el avatar
        // es el último hijo de la fila, así que su borde derecho debe quedar a
        // esos 32px del borde. Si vuelve a quedar hacia el centro, esto falla.
        expect(
          avatar.right,
          closeTo(size.width - 32, 2),
          reason: 'El borde derecho del avatar está en ${avatar.right} y debería '
              'quedar a 32px del borde (${size.width - 32}) en $etiqueta. Si '
              'aparece cerca del centro, el header volvió a dejar la barra vacía '
              'a la derecha.',
        );

        // Y de forma redundante: el avatar vive en el extremo derecho.
        expect(
          avatar.center.dx,
          greaterThan(size.width * 0.85),
          reason: 'El avatar debe estar en el extremo derecho, no centrado: '
              'center=${avatar.center.dx} en un ancho de ${size.width}.',
        );

        // El control de letra queda inmediatamente a la izquierda del avatar.
        expect(
          letra.right,
          lessThanOrEqualTo(avatar.left),
          reason: 'El control de letra debe quedar a la izquierda del avatar '
              '(letra.right=${letra.right}, avatar.left=${avatar.left}).',
        );
        expect(
          letra.right,
          greaterThan(size.width * 0.8),
          reason: 'El control de letra también debe estar a la derecha: '
              'right=${letra.right} en un ancho de ${size.width}.',
        );
      },
    );
  }

  testWidgets(
    'XoloyHeader: la píldora "Modo POS" aparece cuando se pasa subtítulo',
    (tester) async {
      await montarHeader(tester, subtitulo: 'Modo POS');

      expect(
        find.text('Modo POS'),
        findsOneWidget,
        reason: 'Con `subtitulo` y hueco suficiente debe pintarse la píldora '
            'del modo activo.',
      );
    },
  );

  testWidgets(
    'XoloyHeader: sin subtítulo no se pinta la píldora',
    (tester) async {
      await montarHeader(tester);

      expect(
        find.text('Modo POS'),
        findsNothing,
        reason: 'Sin `subtitulo` no debe aparecer la píldora de modo.',
      );
    },
  );

  testWidgets(
    'XoloyHeader: la píldora se oculta cuando no hay hueco (480px)',
    (tester) async {
      await montarHeader(
        tester,
        subtitulo: 'Modo POS',
        size: const Size(480, 800),
      );

      expect(
        find.text('Modo POS'),
        findsNothing,
        reason: 'En pantallas angostas el hueco de la marca es < 280px y la '
            'píldora debe ocultarse para no empujar "Xoloy" al corte.',
      );
    },
  );

  testWidgets(
    'XoloyHeader: el avatar cambia de usuario a vendedor con modoTiendaProvider',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1920, 1080));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      // La foto solo se pinta con sesión iniciada; sin sesión el avatar
      // muestra un ícono vacío (sin Image que inspeccionar). Se sobreescribe
      // el provider en vez de llamar a login(): ese método toca
      // SharedPreferences de verdad, que no responde en el entorno de test
      // (se queda colgado esperando un canal que no existe).
      final container = ProviderContainer(
        overrides: [authProvider.overrideWith(() => _SiempreRegistrado())],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: XoloyTheme.light,
            home: Scaffold(body: XoloyHeader(onPerfilTap: () {})),
          ),
        ),
      );
      await tester.pump();

      Image avatar() => tester.widget<Image>(
            find.descendant(
              of: find.byType(XoloyAvatar),
              matching: find.byType(Image),
            ),
          );

      expect(
        (avatar().image as AssetImage).assetName,
        'assets/perfil_usuario.jpeg',
        reason: 'En Modo Usuario (por defecto) el avatar usa el perfil de usuario.',
      );

      container.read(modoTiendaProvider.notifier).setTienda();
      await tester.pump();

      expect(
        (avatar().image as AssetImage).assetName,
        'assets/perfil_vendedor.jpeg',
        reason: 'Al activar Modo Tienda el avatar debe cambiar al perfil de '
            'vendedor.',
      );
    },
  );
}

/// Arranca ya con sesión iniciada, sin tocar SharedPreferences (a diferencia
/// de [AuthNotifier.build], que sí la consulta).
class _SiempreRegistrado extends AuthNotifier {
  @override
  bool build() => true;
}
